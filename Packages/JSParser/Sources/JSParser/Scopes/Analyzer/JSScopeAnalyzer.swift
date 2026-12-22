/// Builds a `JSScopeAnalysis` from a finished syntax tree.
///
/// It works in three passes. The walk opens scopes, declares names, and records references
/// unresolved, since a name may be used before it is declared. Then Annex B adds the `var` bindings
/// for functions declared in blocks. Then every reference is resolved and every binding's flags are
/// set.
struct JSScopeAnalyzer {
  let tree: JSSyntaxTree

  var analysis = JSScopeAnalysis()

  /// The scope the walk is in.
  var currentScope = JSScopeID(index: 0)

  /// The innermost class scope whose private names are visible, if any.
  var privateScope: JSScopeID?

  /// The identifier bindings of each scope, by name.
  var bindingsByName: [[JSNameID: JSBindingID]] = []

  /// The private name bindings of each class scope, by name.
  var privateBindingsByName: [JSScopeID: [JSNameID: JSBindingID]] = [:]

  /// Functions declared in a block in sloppy mode code, which Annex B may also bind with `var`.
  var annexBCandidates: [JSAnnexBCandidate] = []

  /// Block-level function bindings declared more than once in their block.
  var repeatedFunctionBindings: Set<JSBindingID> = []

  /// The scopes that hold a direct `eval` call.
  var directEvalScopes: [JSScopeID] = []

  /// The `function` scopes that have a binding the arguments object initializes, or would if the
  /// source used the name `arguments`.
  var argumentsObjectScopes: [JSScopeID] = []

  /// The interned name `arguments`, if the source uses it as an identifier.
  let argumentsName: JSNameID?

  /// The name `arguments` the parser interns before it reads the source, so
  /// it is the first entry of `names` with that text: for a function with a
  /// direct `eval`, whose code may use the arguments object though the
  /// source never names it.
  let internedArgumentsName: JSNameID?

  init(tree: JSSyntaxTree) {
    self.tree = tree
    argumentsName = Self.identifierName("arguments", in: tree)
    internedArgumentsName = tree.names.firstIndex(of: "arguments").map {
      JSNameID(index: UInt32($0))
    }
  }

  mutating func analyze() {
    guard case .program(let body, let sourceType, let isStrict) = tree[tree.root].kind else {
      return
    }
    let kind: JSScopeKind = sourceType == .module ? .module : .script
    _ = openScope(kind, node: tree.root, flags: isStrict ? .strict : [])
    visitStatements(body)
    applyAnnexBFunctionHoisting()
    resolveReferences()
    markBindingsVisibleToDirectEval()
    markArgumentsObjects()
  }

  /// The interned identifier for `name`, found by its use in an `identifier` node. `names` also
  /// holds regular expression text, which is not interned, so a search of `names` could find the
  /// wrong entry.
  private static func identifierName(_ name: String, in tree: JSSyntaxTree) -> JSNameID? {
    for node in tree.nodes {
      if case .identifier(let nameID) = node.kind, tree.name(nameID) == name {
        return nameID
      }
    }
    return nil
  }

  // MARK: Scopes

  /// Opens a scope inside the current one and makes it current. Returns the scope that was current,
  /// for `closeScope(returningTo:)`.
  mutating func openScope(
    _ kind: JSScopeKind, node: JSNodeID, flags: JSScopeFlags = []
  ) -> JSScopeID {
    let outer = currentScope
    let scopeID = JSScopeID(index: UInt32(analysis.scopes.count))
    let parent = analysis.scopes.isEmpty ? nil : outer
    var scopeFlags = flags
    if let parent, self[parent].flags.contains(.strict) { scopeFlags.insert(.strict) }
    let functionScope =
      kind.isFunctionBoundary || parent == nil ? scopeID : self[outer].functionScope
    analysis.scopes.append(
      JSScope(
        kind: kind, node: node, parent: parent, functionScope: functionScope, flags: scopeFlags))
    bindingsByName.append([:])
    if analysis.firstScopeByNode[node] == nil {
      analysis.firstScopeByNode[node] = scopeID
    }
    currentScope = scopeID
    return outer
  }

  mutating func closeScope(returningTo outer: JSScopeID) {
    currentScope = outer
  }

  subscript(scopeID: JSScopeID) -> JSScope {
    get { analysis.scopes[Int(scopeID.index)] }
    set { analysis.scopes[Int(scopeID.index)] = newValue }
  }

  subscript(bindingID: JSBindingID) -> JSBinding {
    get { analysis.bindings[Int(bindingID.index)] }
    set { analysis.bindings[Int(bindingID.index)] = newValue }
  }

  /// The scope a `var` declared in the current scope belongs to: the nearest function boundary, or
  /// the `functionBody` scope of a function whose parameters contain expressions.
  var variableScope: JSScopeID {
    var scopeID = currentScope
    while true {
      let scope = self[scopeID]
      if scope.kind.isFunctionBoundary || scope.kind == .functionBody { return scopeID }
      guard let parent = scope.parent else { return scopeID }
      scopeID = parent
    }
  }

  /// Whether the current scope's code is strict mode code.
  var isStrict: Bool { self[currentScope].flags.contains(.strict) }

  // MARK: Bindings

  /// The binding of `name` in `scopeID`, if that scope declares it.
  func binding(named name: JSNameID, in scopeID: JSScopeID) -> JSBindingID? {
    bindingsByName[Int(scopeID.index)][name]
  }

  /// Declares the name of the `identifier` `node` in `scopeID`. A name already declared there is
  /// the same binding; see `JSBinding.kind` for which kind it keeps.
  @discardableResult
  mutating func declare(
    _ node: JSNodeID, as kind: JSBindingKind, in scopeID: JSScopeID
  ) -> JSBindingID? {
    guard case .identifier(let name) = tree[node].kind else { return nil }
    let bindingID = declare(name, as: kind, in: scopeID, node: node)
    analysis.bindingByNode[node] = bindingID
    return bindingID
  }

  /// Declares `name` in `scopeID`, or returns the binding already there.
  mutating func declare(
    _ name: JSNameID, as kind: JSBindingKind, in scopeID: JSScopeID, node: JSNodeID?
  ) -> JSBindingID {
    if let existing = binding(named: name, in: scopeID) {
      let existingKind = self[existing].kind
      if kind == .function, existingKind == .function, self[scopeID].kind == .block {
        repeatedFunctionBindings.insert(existing)
      }
      if kind == .function, existingKind == .var || existingKind == .parameter {
        self[existing].kind = .function
      }
      return existing
    }
    let bindingID = JSBindingID(index: UInt32(analysis.bindings.count))
    analysis.bindings.append(JSBinding(name: name, kind: kind, scope: scopeID, node: node))
    bindingsByName[Int(scopeID.index)][name] = bindingID
    self[scopeID].bindings.append(bindingID)
    return bindingID
  }

  // MARK: References

  /// Records the `identifier` or `privateName` `node` as a reference from the current scope, to be
  /// resolved once every name is declared.
  mutating func reference(_ node: JSNodeID, access: JSReferenceAccess) {
    let scope: JSScopeID
    switch tree[node].kind {
    case .identifier: scope = currentScope
    case .privateName:
      guard let privateScope else { return }
      scope = privateScope
    default: return
    }
    analysis.referenceIndexByNode[node] = analysis.references.count
    analysis.references.append(
      JSReference(node: node, scope: scope, access: access, binding: nil, isDynamic: false))
  }

  /// Sets `flags` on the current function boundary and, through arrow functions, on the function
  /// they take `this`, `arguments`, `new.target`, and `super` from.
  mutating func markFunctionUses(_ flags: JSScopeFlags) {
    var scopeID = self[currentScope].functionScope
    while true {
      self[scopeID].flags.formUnion(flags)
      guard self[scopeID].flags.contains(.arrow), let parent = self[scopeID].parent else { return }
      scopeID = self[parent].functionScope
    }
  }
}

/// A function declared directly in a block in sloppy mode code.
struct JSAnnexBCandidate {
  /// The function's binding in the block.
  var binding: JSBindingID

  /// The block.
  var block: JSScopeID
}
