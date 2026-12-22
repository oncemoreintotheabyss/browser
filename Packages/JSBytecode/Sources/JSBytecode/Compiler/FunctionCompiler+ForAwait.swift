import JSParser

/// `for await` (ECMA-262 section 14.7.5): a `for-of` loop over an async
/// iterator, which awaits each result and the `return` that closes it.
extension FunctionCompiler {
  /// Each step calls `next`, awaits what it returns, and only then checks
  /// that it is an object and reads `done` and `value`; an error in any of
  /// that leaves the loop without closing the iterator. The body is covered
  /// by a handler that closes it (AsyncIteratorClose) and rethrows.
  mutating func compileForAwait(
    _ node: JSNodeID, _ left: JSNodeID, _ right: JSNodeID, _ body: JSNodeID
  )
    throws(JSCompileError)
  {
    guard let awaitRecord = asyncRegister else {
      throw error("for await outside an async function", at: node)
    }
    let labels = pendingLabels
    let scopes = enterScopes(openedBy: node)
    let record = allocate(3)
    let exception = allocate()
    let iterable = try compileOperand(right)
    noteLocation(of: node)
    emit(.getAsyncIterator(record, iterable))
    pendingLabels = labels
    pushLoop()
    let top = here
    let value = allocate()
    emit(.iteratorNext(value, record))
    emitAwait(value, record: awaitRecord, into: value)
    let exit = emitJump { .iteratorResultValue(value, value, $0) }
    let start = here
    controls.append(ControlEntry(kind: .iterator(record, isAsync: true)))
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
    emitAsyncIteratorCloseAfterThrow(record, awaitRecord: awaitRecord)
    emit(.throw(exception))
    bind(exit, to: here)
    popLoop(continueTarget: top)
    leaveScopes(scopes)
  }

  /// IteratorClose, or for `for await` AsyncIteratorClose with a normal
  /// completion: `return`'s result is awaited and must be an object.
  mutating func emitIteratorClose(_ record: Register, isAsync: Bool) {
    guard isAsync, let awaitRecord = asyncRegister else {
      emit(.iteratorClose(record, false))
      return
    }
    let mark = nextRegister
    let result = allocate()
    let skip = emitJump { .asyncIteratorReturn(result, record, $0) }
    emitAwait(result, record: awaitRecord, into: result)
    emit(.throwIfNotObject(result))
    bind(skip, to: here)
    release(to: mark)
  }

  /// AsyncIteratorClose with a throw completion: `return` is called and
  /// its result awaited, but what either throws is dropped by a handler of
  /// its own, so the original exception is what the loop throws.
  private mutating func emitAsyncIteratorCloseAfterThrow(
    _ record: Register, awaitRecord: Register
  ) {
    let mark = nextRegister
    let result = allocate()
    let ignored = allocate()
    let start = here
    let skip = emitJump { .asyncIteratorReturn(result, record, $0) }
    emitAwait(result, record: awaitRecord, into: result)
    code.handlers.append(
      ExceptionHandler(start: start.position, end: here.position, handler: here, register: ignored)
    )
    bind(skip, to: here)
    release(to: mark)
  }
}
