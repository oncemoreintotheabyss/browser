import JSParser

/// `yield` (ECMA-262 section 15.5.5).
extension FunctionCompiler {
  /// Suspends the generator with the value, and on resumption does what
  /// the resumption asks: `next(v)` makes `v` the expression's value,
  /// `throw(e)` throws `e` here, and `return(v)` returns `v` from here,
  /// through any `finally` blocks. In an async generator the value is
  /// awaited before it is yielded, and so is the value of a `return(v)`
  /// (AsyncGeneratorUnwrapYieldResumption).
  mutating func compileYield(
    _ argument: JSNodeID?,
    isDelegate: Bool,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    guard let generator = generatorRegister else {
      throw error("yield outside a generator body", at: node)
    }
    if isDelegate, asyncGeneratorRegister != nil, let argument {
      try compileAsyncYieldDelegate(argument, generator: generator, into: destination, at: node)
      return
    }
    if isDelegate, let argument {
      try compileYieldDelegate(argument, generator: generator, into: destination, at: node)
      return
    }
    let mark = nextRegister
    let value = allocate()
    if let argument {
      try compileExpression(argument, into: value)
    } else {
      emit(.loadUndefined(value))
    }
    if asyncGeneratorRegister != nil {
      noteLocation(of: node)
      emitAwait(value, record: generator, into: value)
    }
    let resume = allocate(2)
    let mode = resume.advanced(by: 1)
    noteLocation(of: node)
    emit(.yield(resume, value, generator))
    let test = allocate()
    let code = allocate()
    emit(.loadInteger(code, 1))
    emit(.strictEqual(test, mode, code))
    let notThrow = emitJump { .jumpIfFalse(test, $0) }
    emit(.throw(resume))
    bind(notThrow, to: here)
    emit(.loadInteger(code, 2))
    emit(.strictEqual(test, mode, code))
    let notReturn = emitJump { .jumpIfFalse(test, $0) }
    emitReturn(returnedValue(resume))
    bind(notReturn, to: here)
    emit(.move(destination, resume))
    release(to: mark)
  }

  /// `yield*`: steps the inner iterator with whatever each resumption
  /// sends, yielding its results as they are, until it is done. The value
  /// it finishes with is the expression's, or, after a `return(v)`, what
  /// the generator returns.
  private mutating func compileYieldDelegate(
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
    try compileExpression(argument, into: result)
    noteLocation(of: node)
    emit(.getIterator(first, result))
    emit(.loadUndefined(resume))
    emit(.loadInteger(mode, 0))
    let loop = here
    let done = emitJump { .delegateStep(result, first, $0) }
    emit(.yieldDelegate(resume, result, generator))
    emit(.jump(loop))
    bind(done, to: here)
    let test = allocate()
    let code = allocate()
    emit(.loadInteger(code, 2))
    emit(.strictEqual(test, mode, code))
    let notReturn = emitJump { .jumpIfFalse(test, $0) }
    emitReturn(result)
    bind(notReturn, to: here)
    emit(.move(destination, result))
    release(to: mark)
  }
}
