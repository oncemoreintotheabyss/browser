import JSParser

/// Calls in tail position in strict code (ECMA-262 section 15.10): a call
/// whose value is the function's result becomes a `tailCall`, so the callee
/// can take the caller's frame.
extension FunctionCompiler {
  /// Whether a value returned here leaves the function at once: strict
  /// code, not a generator or an async function, and no `catch` to run,
  /// `finally` to run, or iterator to close on the way out.
  var returnsInTailPosition: Bool {
    guard isStrict, code.kind != .generator, asyncRegister == nil, catchingDepth == 0 else {
      return false
    }
    return controls.allSatisfy { entry in
      switch entry.kind {
      case .finally, .iterator: false
      case .labeledBlock, .loop, .switchStatement: true
      }
    }
  }

  /// Returns the value of `expression`, which is in tail position: a
  /// conditional returns from each branch, and a call that is the last
  /// thing evaluated becomes a `tailCall` (the end of `a || f()`, `a, f()`,
  /// a tagged template).
  mutating func compileTailReturn(_ expression: JSNodeID) throws(JSCompileError) {
    switch tree[expression].kind {
    case .parenthesizedExpression(let inner):
      try compileTailReturn(inner)
    case .conditionalExpression(let test, let consequent, let alternate):
      let mark = nextRegister
      let condition = try compileOperand(test)
      let toAlternate = emitJump { .jumpIfFalse(condition, $0) }
      release(to: mark)
      try compileTailReturn(consequent)
      bind(toAlternate, to: here)
      try compileTailReturn(alternate)
    default:
      let mark = nextRegister
      let value = allocate()
      try compileExpression(expression, into: value)
      switch code.instructions.last {
      case .call(let destination, let first, let count) where destination == value:
        code.instructions[code.instructions.count - 1] = .tailCall(destination, first, count)
      case .directEval(let destination, _, _, let site) where destination == value:
        code.directEvalSites[Int(site.index)].isInTailPosition = true
      default: break
      }
      emit(.return(value))
      release(to: mark)
    }
  }
}
