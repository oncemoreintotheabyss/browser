import JSParser

/// `using` declarations (ECMA-262 section 14.3.1 and explicit resource
/// management): a statement list that declares one gets a DisposeCapability
/// in a register, each declaration adds its value to it, and every way out
/// of the list disposes its resources, newest first, as a `finally` block
/// would run.
extension FunctionCompiler {
  /// Compiles the statements of a block, a function body, a static block,
  /// or a module, disposing the resources of the `using` declarations
  /// among them.
  mutating func compileStatementList(_ statements: [JSNodeID]) throws(JSCompileError) {
    guard declaresUsing(statements) else {
      for statement in statements { try compileStatement(statement) }
      return
    }
    try compileDisposing { compiler throws(JSCompileError) in
      for statement in statements { try compiler.compileStatement(statement) }
    }
  }

  /// Whether any of the statements is a `using` declaration.
  func declaresUsing(_ statements: [JSNodeID]) -> Bool {
    statements.contains { isUsingDeclaration($0) }
  }

  func isUsingDeclaration(_ statement: JSNodeID) -> Bool {
    guard case .variableDeclaration(let kind, _) = tree[statement].kind else { return false }
    return kind == .using
  }

  /// Compiles `body` with a new DisposeCapability for the `using`
  /// declarations in it, and disposes its resources on falling out,
  /// `break`, `continue`, `return`, and a throw, then goes on with that
  /// exit. A throw while disposing replaces the exit; after a throw, the
  /// errors are chained in SuppressedErrors.
  ///
  /// ECMA-262 section 7.5.6: <https://tc39.es/ecma262/#sec-disposeresources>
  mutating func compileDisposing(
    _ body: (inout FunctionCompiler) throws(JSCompileError) -> Void
  ) throws(JSCompileError) {
    let mark = nextRegister
    let capability = allocate()
    emit(.newDisposeCapability(capability))
    let state = FinallyState(completionKind: allocate(), completionValue: allocate())
    controls.append(ControlEntry(kind: .finally(state)))
    disposeCapabilities.append(capability)
    let start = here
    try body(&self)
    let end = here
    disposeCapabilities.removeLast()
    emit(.loadInteger(state.completionKind, 0))
    let fallIn = emitJump { .jump($0) }
    code.handlers.append(
      ExceptionHandler(
        start: start.position, end: end.position, handler: here, register: state.completionValue))
    emit(.loadInteger(state.completionKind, 1))
    guard case .finally(let finished) = controls.removeLast().kind else { return }
    bind(finished.entries + [fallIn], to: here)
    emitDisposal(capability, state)
    emitFinallyDispatch(finished)
    release(to: mark)
  }

  /// DisposeResources with the completion the `finally` state holds: a
  /// throw (kind 1) or a normal one.
  private mutating func emitDisposal(_ capability: Register, _ state: FinallyState) {
    let mark = nextRegister
    let throwKind = allocate()
    let isThrow = allocate()
    emit(.loadInteger(throwKind, 1))
    emit(.strictEqual(isThrow, state.completionKind, throwKind))
    let normal = emitJump { .jumpIfFalse(isThrow, $0) }
    emit(.disposeResourcesAfterThrow(capability, state.completionValue))
    bind(normal, to: here)
    emit(.disposeResources(capability))
    release(to: mark)
  }

  /// A `using` declaration's binding: its value is added to the innermost
  /// DisposeCapability, then the binding is initialized with it.
  mutating func compileUsingDeclaration(_ declarations: JSNodeList) throws(JSCompileError) {
    guard let capability = disposeCapabilities.last else {
      throw error(
        "A using declaration outside a statement list", at: tree[declarations].first ?? tree.root)
    }
    for declarator in tree[declarations] {
      guard case .variableDeclarator(let target, let initializer) = tree[declarator].kind,
        let initializer
      else { continue }
      let mark = nextRegister
      let value = allocate()
      try compileValue(initializer, named: namingName(of: target), into: value)
      emit(.addDisposableResource(capability, value))
      try bindPattern(target, from: value, mode: .initialize)
      release(to: mark)
    }
  }
}
