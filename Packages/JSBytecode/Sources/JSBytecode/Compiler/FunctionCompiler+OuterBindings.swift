import JSParser

/// A `with` scope a reference passes: one of the tree's, or, in direct
/// eval code, one of its caller's.
enum WithScope: Equatable {
  case local(JSScopeID)
  /// The `with` at this depth of the direct eval site's scopes.
  case outer(depth: Int)
  /// The eval variables object of a function scope of the tree with a
  /// sloppy direct eval: asked like a `with` object, but it is never
  /// `this`.
  case evalVariables(JSScopeID)
  /// The eval variables object in a slot of the environment at this depth
  /// of the direct eval site's scopes.
  case outerEvalVariables(depth: Int, slot: UInt16)

  /// Whether a function found in it is called with it as `this`.
  var isWith: Bool {
    switch self {
    case .local, .outer: true
    case .evalVariables, .outerEvalVariables: false
    }
  }
}

/// A binding of a direct eval's caller, at a depth of its site's scopes.
struct OuterBinding {
  var depth: Int
  var binding: DirectEvalBinding
}

extension CompilationUnit {
  /// Whether the tree's top-level variable environment is the global
  /// environment: always but for direct eval code in a function.
  var rootDeclaresVariablesGlobally: Bool {
    directEvalSite?.declaresVariablesGlobally ?? true
  }
}

/// Direct eval code's references to its caller's bindings: a name no scope
/// of the tree declares is looked for in the site's scopes, innermost
/// first, and reached through the eval code's [[Environment]], which is the
/// environment in the site's register.
extension FunctionCompiler {
  /// The caller's `with` scopes in front of the binding of `name`.
  func outerWithScopes(named name: [UInt16]) -> [WithScope] {
    guard let site = unit.directEvalSite else { return [] }
    var scopes: [WithScope] = []
    for (depth, scope) in site.scopes.enumerated() {
      if scope.isWith {
        scopes.append(.outer(depth: depth))
      } else if scope.bindings.contains(where: { $0.name == name }) {
        break
      } else if let slot = scope.evalVariablesSlot {
        scopes.append(.outerEvalVariables(depth: depth, slot: slot))
      }
    }
    return scopes
  }

  /// EvalDeclarationInstantiation for sloppy direct eval code inside a
  /// function: each `var` and function name its caller's variable
  /// environment has no binding for becomes a property of the environment's
  /// eval variables object.
  ///
  /// ECMA-262 section 19.2.1.3: <https://tc39.es/ecma262/#sec-evaldeclarationinstantiation>
  mutating func declareCallerVariables() {
    guard let site = unit.directEvalSite,
      let depth = site.scopes.firstIndex(where: { $0.evalVariablesSlot != nil }),
      let slot = site.scopes[depth].evalVariablesSlot
    else { return }
    let staticNames = Set(site.scopes[depth].bindings.map(\.name))
    var object: Register?
    for bindingID in analysis[analysis.rootScope].bindings
    where unit.placement(of: bindingID) == .callerVariable {
      let bindingName = Array(tree.name(analysis[bindingID].name).utf16)
      guard !staticNames.contains(bindingName) else { continue }
      let variables = object ?? allocate()
      if object == nil {
        let access = outerAccess(depth: depth, slot: slot)
        emit(.evalVariables(variables, access.environment, access.hops, access.slot))
        object = variables
      }
      emit(.declareEvalVariable(variables, name(bindingName)))
    }
  }

  /// PutValue to a sloppy direct eval's `var` or function in its caller's
  /// variable environment: the eval variables object if it has the name,
  /// else the caller's binding, else the global. A declaration
  /// (`.initialize`: a function's instantiation, or Annex B's copy of a
  /// block function) sets the variable environment's binding itself, past
  /// the caller's `with` objects (B.3.2.3).
  mutating func writeCallerVariable(_ node: JSNodeID, from value: Register, mode: WriteMode)
    throws(JSCompileError)
  {
    guard case .identifier(let nameID) = tree[node].kind else {
      throw error("A caller variable that is not an identifier", at: node)
    }
    let scopes = outerWithScopes(named: Array(tree.name(nameID).utf16)).filter {
      mode == .assign || !$0.isWith
    }
    guard !scopes.isEmpty else {
      writeOuterOrGlobal(node, from: value)
      return
    }
    let mark = nextRegister
    let object = try resolveWithObject(node, through: scopes)
    let toStatic = emitJump { .jumpIfUndefined(object, $0) }
    emit(.setWithBinding(object, name(ofIdentifier: node), value))
    let toEnd = emitJump { .jump($0) }
    bind(toStatic, to: here)
    writeOuterOrGlobal(node, from: value)
    bind(toEnd, to: here)
    release(to: mark)
  }

  /// The caller's binding an identifier no scope of the tree declares
  /// names, if it has one.
  func outerBinding(ofIdentifier node: JSNodeID) -> OuterBinding? {
    guard case .identifier(let nameID) = tree[node].kind else { return nil }
    return outerBinding(named: Array(tree.name(nameID).utf16))
  }

  /// The caller's private name a `privateName` node no class of the tree
  /// declares names, if it has one.
  func outerBinding(ofPrivateName node: JSNodeID) -> OuterBinding? {
    guard case .privateName(let nameID) = tree[node].kind else { return nil }
    return outerBinding(named: Array(("#" + tree.name(nameID)).utf16))
  }

  private func outerBinding(named name: [UInt16]) -> OuterBinding? {
    guard let site = unit.directEvalSite else { return nil }
    for (depth, scope) in site.scopes.enumerated() {
      if let binding = scope.bindings.first(where: { $0.name == name }) {
        return OuterBinding(depth: depth, binding: binding)
      }
    }
    return nil
  }

  /// A slot of the environment at `depth` of the site's scopes, from here:
  /// past every environment this code has opened and the ones its
  /// functions close over, back to the eval code's [[Environment]].
  mutating func outerAccess(depth: Int, slot: UInt16) -> SlotAccess {
    let beyond = outerScopes.count + depth
    if let innermost = openEnvironments.last {
      let hops = openEnvironments.count + beyond
      return SlotAccess(environment: innermost.register, hops: UInt16(hops), slot: slot)
    }
    usesClosureEnvironment = true
    return SlotAccess(environment: closureEnvironment, hops: UInt16(beyond), slot: slot)
  }

  /// GetValue of a caller's binding; a lexical one may be uninitialized.
  mutating func readOuter(_ outer: OuterBinding, into destination: Register) {
    let access = outerAccess(depth: outer.depth, slot: outer.binding.slot)
    emit(.getSlot(destination, access.environment, access.hops, access.slot))
    if outer.binding.kind != .variable && outer.binding.kind != .privateName {
      emit(.checkInitialized(destination, name(outer.binding.name)))
    }
  }

  /// PutValue to a caller's binding: SetMutableBinding, which checks a
  /// lexical binding is initialized and refuses an immutable one.
  mutating func writeOuter(_ outer: OuterBinding, from value: Register) {
    let access = outerAccess(depth: outer.depth, slot: outer.binding.slot)
    let bindingName = name(outer.binding.name)
    if outer.binding.kind != .variable && outer.binding.kind != .functionName {
      let mark = nextRegister
      let current = allocate()
      emit(.getSlot(current, access.environment, access.hops, access.slot))
      emit(.checkInitialized(current, bindingName))
      release(to: mark)
    }
    switch outer.binding.kind {
    case .variable, .lexical, .parameter:
      emit(.setSlot(access.environment, access.hops, access.slot, value))
    case .constant, .privateName: emit(.throwConstantAssignment(bindingName))
    case .functionName: if isStrict { emit(.throwConstantAssignment(bindingName)) }
    }
  }
}
