import JSParser

/// Async functions (ECMA-262 section 27.7) and `await` (15.8).
extension FunctionCompiler {
  /// For an async function, makes its record and promise before anything
  /// else runs, and returns where the code that rejects the promise
  /// instead of throwing starts. An async generator has no record of its
  /// own: its generator object is made after declaration instantiation,
  /// and its body's errors are handled from there.
  mutating func startAsyncFunction() -> Label? {
    guard code.flags.contains(.async), code.kind != .generator else { return nil }
    let record = allocate()
    asyncRegister = record
    emit(.asyncFunctionStart(record))
    return here
  }

  /// Covers the code from `start` with a handler that rejects the
  /// promise with what was thrown: declaration instantiation's errors as
  /// well as the body's (EvaluateAsyncFunctionBody and AsyncBlockStart).
  mutating func finishAsyncFunction(from start: Label?) {
    guard let start, let record = asyncRegister else { return }
    let exception = allocate()
    code.handlers.append(
      ExceptionHandler(
        start: start.position, end: here.position, handler: here, register: exception))
    emit(.asyncFunctionReject(record, exception))
  }

  /// An async generator's generator object, which its `await`s suspend;
  /// nil in any other function.
  var asyncGeneratorRegister: Register? {
    code.kind == .generator ? asyncRegister : nil
  }

  /// `return value` in an async generator awaits the value first
  /// (ReturnStatement's evaluation); anywhere else the value is returned
  /// as it is.
  mutating func returnedValue(_ value: Register) -> Register {
    guard let generator = asyncGeneratorRegister else { return value }
    let awaited = allocate()
    emitAwait(value, record: generator, into: awaited)
    return awaited
  }

  /// Leaves the function with the value: an async function resolves its
  /// promise with it and returns the promise; an async generator completes
  /// its request with it.
  mutating func emitFunctionReturn(_ value: Register) {
    if let record = asyncRegister {
      emit(.asyncFunctionResolve(record, value))
    } else {
      emit(.return(value))
    }
  }

  /// `await`: suspends the function until the value settles, then makes
  /// what it fulfilled with the expression's value, or throws what it
  /// rejected with here.
  mutating func compileAwait(
    _ argument: JSNodeID,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    guard let record = asyncRegister else {
      throw error("await outside an async function", at: node)
    }
    let mark = nextRegister
    let value = allocate()
    try compileExpression(argument, into: value)
    noteLocation(of: node)
    emitAwait(value, record: record, into: destination)
    release(to: mark)
  }

  /// Awaits the value in a register: the destination receives what it
  /// fulfilled with, or what it rejected with is thrown here.
  mutating func emitAwait(_ value: Register, record: Register, into destination: Register) {
    let mark = nextRegister
    let resume = allocate(2)
    let mode = resume.advanced(by: 1)
    emit(.await(resume, value, record))
    let fulfilled = emitJump { .jumpIfFalse(mode, $0) }
    emit(.throw(resume))
    bind(fulfilled, to: here)
    emit(.move(destination, resume))
    release(to: mark)
  }
}
