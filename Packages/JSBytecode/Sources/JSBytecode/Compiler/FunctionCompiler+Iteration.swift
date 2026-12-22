import JSParser

/// `for-in` and `for-of` (14.7.5).
extension FunctionCompiler {
  mutating func compileForIn(
    _ node: JSNodeID, _ left: JSNodeID, _ right: JSNodeID, _ body: JSNodeID
  )
    throws(JSCompileError)
  {
    let labels = pendingLabels
    try compileAnnexBInitializer(left)
    let scopes = enterScopes(openedBy: node)
    let state = allocate(3)
    let object = try compileOperand(right)
    emit(.forInPrepare(state, object))
    pendingLabels = labels
    pushLoop()
    let top = here
    let key = allocate()
    let exit = emitJump { .forInNext(key, state, $0) }
    renewEnvironment(since: scopes)
    try bindForHead(left, from: key)
    try compileStatement(body)
    emit(.jump(top))
    bind(exit, to: here)
    popLoop(continueTarget: top)
    leaveScopes(scopes)
  }

  /// `for (var x = initializer in object)`, which sloppy mode allows
  /// (Annex B.3.5): the initializer is assigned first.
  private mutating func compileAnnexBInitializer(_ left: JSNodeID) throws(JSCompileError) {
    guard case .variableDeclaration(.var, let declarations) = tree[left].kind,
      let declarator = tree[declarations].first,
      case .variableDeclarator(let target, let initializer?) = tree[declarator].kind
    else { return }
    let mark = nextRegister
    let value = allocate()
    try compileValue(initializer, named: namingName(of: target), into: value)
    try bindPattern(target, from: value, mode: .assign)
    release(to: mark)
  }

  /// A `for-of` loop. The iterator is closed by every exit but running out
  /// of values: `break` and `return` through the control stack, an
  /// exception through a handler around the body.
  mutating func compileForOf(
    _ node: JSNodeID, _ left: JSNodeID, _ right: JSNodeID, _ body: JSNodeID
  )
    throws(JSCompileError)
  {
    let labels = pendingLabels
    let scopes = enterScopes(openedBy: node)
    let record = allocate(3)
    let exception = allocate()
    let iterable = try compileOperand(right)
    emit(.getIterator(record, iterable))
    pendingLabels = labels
    pushLoop()
    let top = here
    let value = allocate()
    let exit = emitJump { .iteratorStep(value, record, $0) }
    let start = here
    controls.append(ControlEntry(kind: .iterator(record, isAsync: false)))
    renewEnvironment(since: scopes)
    if isUsingDeclaration(left) {
      // Each iteration's resource is disposed when its body ends.
      try compileDisposing(isAsync: isAwaitUsingDeclaration(left)) {
        compiler throws(JSCompileError) in
        try compiler.bindForHead(left, from: value)
        try compiler.compileStatement(body)
      }
    } else {
      try bindForHead(left, from: value)
      try compileStatement(body)
    }
    controls.removeLast()
    let end = here
    emit(.jump(top))
    code.handlers.append(
      ExceptionHandler(start: start.position, end: end.position, handler: here, register: exception)
    )
    emit(.iteratorClose(record, true))
    emit(.throw(exception))
    bind(exit, to: here)
    popLoop(continueTarget: top)
    leaveScopes(scopes)
  }
}
