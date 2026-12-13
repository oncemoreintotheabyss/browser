import JSParser

/// `yield*` in an async generator (ECMA-262 section 15.5.5, with
/// generatorKind async).
extension FunctionCompiler {
  /// Steps the inner async iterator with whatever each resumption sends,
  /// awaits each result, and yields its value (not awaited again) until it
  /// is done. Its value then is the expression's, or, after a `return(v)`,
  /// what the generator returns. A `return(v)` resumption's value is
  /// awaited before it is sent on (AsyncGeneratorUnwrapYieldResumption),
  /// and a rejection there is sent on as a `throw`.
  mutating func compileAsyncYieldDelegate(
    _ argument: JSNodeID,
    generator: Register,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let mark = nextRegister
    let first = allocate(5)
    let resume = first.advanced(by: 3)
    let mode = first.advanced(by: 4)
    let result = allocate()
    let value = allocate()
    try compileExpression(argument, into: result)
    noteLocation(of: node)
    emit(.getAsyncIterator(first, result))
    emit(.loadUndefined(resume))
    emit(.loadInteger(mode, 0))
    let loop = here
    let noMethod = emitJump { .asyncDelegateStep(result, first, $0) }
    emitAwait(result, record: generator, into: result)
    let done = emitJump { .iteratorResultValue(value, result, $0) }
    emit(.yield(resume, value, generator))
    emitUnwrapReturnResumption(resume, mode: mode, generator: generator)
    emit(.jump(loop))
    bind(done, to: here)
    emit(.getProperty(value, result, name(Array("value".utf16))))
    emitReturnIfReturning(value, mode: mode)
    emit(.move(destination, value))
    let end = emitJump { .jump($0) }
    bind(noMethod, to: here)
    emitMissingMethod(first, generator: generator, value: value)
    bind(end, to: here)
    release(to: mark)
  }

  /// After a `return(v)` resumption, awaits `v` in place; if it rejects,
  /// the reason is sent on as a `throw` instead.
  private mutating func emitUnwrapReturnResumption(
    _ resume: Register, mode: Register, generator: Register
  ) {
    let mark = nextRegister
    let test = allocate()
    emit(.loadInteger(test, 2))
    emit(.strictEqual(test, mode, test))
    let notReturn = emitJump { .jumpIfFalse(test, $0) }
    let start = here
    emitAwait(resume, record: generator, into: resume)
    let skip = emitJump { .jump($0) }
    code.handlers.append(
      ExceptionHandler(start: start.position, end: here.position, handler: here, register: resume))
    emit(.loadInteger(mode, 1))
    bind(skip, to: here)
    bind(notReturn, to: here)
    release(to: mark)
  }

  /// Returns the value from the generator when the resumption was a
  /// `return(v)`.
  private mutating func emitReturnIfReturning(_ value: Register, mode: Register) {
    let mark = nextRegister
    let test = allocate()
    emit(.loadInteger(test, 2))
    emit(.strictEqual(test, mode, test))
    let notReturn = emitJump { .jumpIfFalse(test, $0) }
    emitReturn(value)
    bind(notReturn, to: here)
    release(to: mark)
  }

  /// The inner iterator has no method for the resumption. For `return(v)`,
  /// the generator returns `v`, awaited. For `throw(e)`, the inner iterator
  /// is closed (AsyncIteratorClose) and a TypeError thrown, since it cannot
  /// be told about the exception.
  private mutating func emitMissingMethod(
    _ first: Register, generator: Register, value: Register
  ) {
    let resume = first.advanced(by: 3)
    let mode = first.advanced(by: 4)
    let mark = nextRegister
    let test = allocate()
    emit(.loadInteger(test, 2))
    emit(.strictEqual(test, mode, test))
    let isThrow = emitJump { .jumpIfFalse(test, $0) }
    emitAwait(resume, record: generator, into: value)
    emitReturn(value)
    bind(isThrow, to: here)
    emitIteratorClose(first, isAsync: true)
    let message = constant(.string(Array("The iterator does not provide a 'throw' method".utf16)))
    emit(.throwTypeError(message))
    release(to: mark)
  }
}
