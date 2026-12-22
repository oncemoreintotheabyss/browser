import JSParser

extension CompilationUnit {
  /// A binding goes in a register unless something outlives the frame or
  /// reaches it by name: a Script's top-level bindings are global, captured
  /// bindings and private names get a slot in their scope's environment, and a named function
  /// expression's name is the callee itself unless captured.
  mutating func placeBindings() {
    for (index, scope) in analysis.scopes.enumerated() {
      if scope.kind == .module {
        placeModuleBindings(of: scope, at: index)
        continue
      }
      if scope.kind == .script && !isEval {
        for binding in scope.bindings { placements[Int(binding.index)] = .global }
        continue
      }
      if scope.kind == .script {
        placeGlobalEvalBindings(of: scope)
      }
      var slots: UInt16 = 0
      let mapsParameters = mapsParameters(scope)
      for bindingID in scope.bindings
      where placements[Int(bindingID.index)] != .global
        && placements[Int(bindingID.index)] != .callerVariable
      {
        let binding = analysis[bindingID]
        // The analysis resolves a private name from its class's scope, not
        // the function using it, so it never marks one captured; nearly all
        // are used by methods and initializers, so all get a slot. A mapped
        // arguments object reads and writes its parameters' slots.
        if binding.flags.contains(.captured) || binding.kind == .privateName
          || (mapsParameters && binding.kind == .parameter)
        {
          placements[Int(bindingID.index)] = .slot(slots)
          slots += 1
        } else if binding.kind == .functionName {
          placements[Int(bindingID.index)] = .callee
        }
      }
      // A function with a sloppy direct eval keeps the eval's `var`s in an
      // object in one more slot.
      if scope.flags.contains(.sloppyDirectEval), scope.kind != .script {
        evalVariablesSlots[JSScopeID(index: UInt32(index))] = slots
        slots += 1
      }
      // A `with` scope's one slot holds its object, for closures made in
      // its body.
      slotCounts[index] = scope.kind == .with ? 1 : Int(slots)
    }
  }

  /// A Module's top-level bindings, its imports included, all live in the
  /// module environment, which exists and is linked before the module's
  /// code runs. One more slot holds `*default*` when the default export
  /// has no name of its own.
  private mutating func placeModuleBindings(of scope: JSScope, at index: Int) {
    var slots: UInt16 = 0
    for bindingID in scope.bindings {
      placements[Int(bindingID.index)] = .slot(slots)
      slots += 1
    }
    if exportsAnonymousDefault {
      defaultExportSlot = slots
      slots += 1
    }
    slotCounts[index] = Int(slots)
  }

  /// Whether the Module has `export default` of an expression, or of a
  /// function or class declaration without a name.
  private var exportsAnonymousDefault: Bool {
    guard case .program(let body, _, _) = tree[tree.root].kind else { return false }
    for item in tree[body] {
      guard case .exportDefaultDeclaration(let declaration) = tree[item].kind else { continue }
      switch tree[declaration].kind {
      case .functionDeclaration(let function): return function.name == nil
      case .classDeclaration(let parts): return parts.name == nil
      default: return true
      }
    }
    return false
  }

  /// Indirect eval code's top level: in sloppy mode its `var` and function
  /// bindings are the global object's (EvalDeclarationInstantiation with the
  /// global environment as varEnv); its lexical bindings, and in strict mode
  /// all of them, are in its own environment and placed as a block's are.
  ///
  /// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
  private mutating func placeGlobalEvalBindings(of scope: JSScope) {
    guard !scope.flags.contains(.strict), directEvalSite?.isStrict != true else { return }
    let placement: BindingPlacement =
      directEvalSite?.declaresVariablesGlobally == false ? .callerVariable : .global
    for bindingID in scope.bindings {
      switch analysis[bindingID].kind {
      case .var, .function: placements[Int(bindingID.index)] = placement
      default: break
      }
    }
  }

  /// Whether the scope is a function's whose arguments object is mapped: a
  /// sloppy mode function with simple parameters that needs one
  /// (FunctionDeclarationInstantiation step 22).
  ///
  /// ECMA-262 section 10.2.11: <https://tc39.es/ecma262/#sec-functiondeclarationinstantiation>
  func mapsParameters(_ scope: JSScope) -> Bool {
    guard scope.flags.contains(.needsArgumentsObject), !scope.flags.contains(.strict) else {
      return false
    }
    switch tree[scope.node].kind {
    case .functionDeclaration(let function), .functionExpression(let function):
      return function.flags.contains(.simpleParameters) && !function.flags.contains(.strict)
    default: return false
    }
  }

  /// A reference to a lexical binding, or to a parameter of a list with
  /// defaults or patterns, needs a check unless it is in the same function
  /// as the binding, after the end of its declaration, and the declaration
  /// is not in a `switch` (whose cases can jump over it). Straight-line code
  /// in one function cannot reach a later statement of a block without
  /// running the declarations before it; a loop starts the block over.
  mutating func findCheckedReferences() {
    markParameterDeclarations()
    for reference in analysis.references {
      guard let bindingID = reference.binding, placement(of: bindingID) != .global else { continue }
      let binding = analysis[bindingID]
      guard binding.kind.isLexical || binding.kind == .parameter else { continue }
      let declarationEnd = binding.node.flatMap { declarationEnds[$0] }
      if binding.kind == .parameter, declarationEnd == nil { continue }
      let sameFunction =
        analysis[reference.scope].functionScope == analysis[binding.scope].functionScope
      let isAfter = declarationEnd.map { tree[reference.node].range.start >= $0 } ?? false
      if sameFunction, isAfter, !isSwitchScope(binding.scope) { continue }
      checkedReferences.insert(reference.node)
      checkedBindings.insert(bindingID)
    }
  }

  func isSwitchScope(_ scope: JSScopeID) -> Bool {
    if case .switchStatement = tree[analysis[scope].node].kind { return true }
    return false
  }

  /// Parameters of a list with defaults or patterns are initialized in
  /// order (IteratorBindingInitialization), each at the end of its element.
  private mutating func markParameterDeclarations() {
    for node in tree.nodes {
      let function: JSFunction
      switch node.kind {
      case .functionDeclaration(let parts), .functionExpression(let parts),
        .arrowFunctionExpression(let parts):
        function = parts
      default: continue
      }
      guard !function.flags.contains(.simpleParameters) else { continue }
      for parameter in tree[function.parameters] {
        for identifier in PatternNames.identifiers(in: parameter, tree: tree) {
          declarationEnds[identifier] = tree[parameter].range.end
        }
      }
    }
  }
}
