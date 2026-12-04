import JSParser

/// `yield` (ECMA-262 section 15.5.5).
extension FunctionCompiler {
  /// Suspends the generator with the value, and on resumption does what
  /// the resumption asks: `next(v)` makes `v` the expression's value,
  /// `throw(e)` throws `e` here, and `return(v)` returns `v` from here,
  /// through any `finally` blocks.
  mutating func compileYield(
    _ argument: JSNodeID?,
    isDelegate: Bool,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    guard let generator = generatorRegister else {
      throw error("yield outside a generator body", at: node)
    }
    if isDelegate { throw error("yield* is not supported yet", at: node) }
    let mark = nextRegister
    let value = allocate()
    if let argument {
      try compileExpression(argument, into: value)
    } else {
      emit(.loadUndefined(value))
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
    emitReturn(resume)
    bind(notReturn, to: here)
    emit(.move(destination, resume))
    release(to: mark)
  }
}
