import JSParser

/// `switch` (14.12) and `try` (14.15).
extension FunctionCompiler {
  mutating func compileSwitch(_ node: JSNodeID, _ discriminant: JSNodeID, _ cases: JSNodeList)
    throws(JSCompileError)
  {
    let labels = pendingLabels
    pendingLabels = []
    let outer = nextRegister
    let value = allocate()
    try compileExpression(discriminant, into: value)
    let scopes = enterScopes(openedBy: node)
    let clauses = Array(tree[cases])
    try hoistFunctions(
      in: clauses.flatMap { clause -> [JSNodeID] in
        guard case .switchCase(_, let consequent) = tree[clause].kind else { return [] }
        return Array(tree[consequent])
      })
    let declaresUsing = clauses.contains { clause in
      guard case .switchCase(_, let consequent) = tree[clause].kind else { return false }
      return self.declaresUsing(Array(tree[consequent]))
    }
    if declaresUsing {
      try compileDisposing { compiler throws(JSCompileError) in
        try compiler.compileCaseBlock(clauses, value, labels: labels)
      }
    } else {
      try compileCaseBlock(clauses, value, labels: labels)
    }
    leaveScopes(scopes)
    release(to: outer)
  }

  /// The clauses: the tests in order, then the statements from the clause
  /// that matched. A `using` declaration in one is disposed with the whole
  /// block, whose `break`s end inside it.
  private mutating func compileCaseBlock(
    _ clauses: [JSNodeID],
    _ value: Register,
    labels: [JSNameID]
  ) throws(JSCompileError) {
    var entries: [Int?] = []
    var defaultPosition: Int?
    for (position, clause) in clauses.enumerated() {
      guard case .switchCase(let test, _) = tree[clause].kind, let test else {
        defaultPosition = position
        entries.append(nil)
        continue
      }
      let mark = nextRegister
      let candidate = try compileOperand(test)
      let matches = allocate()
      emit(.strictEqual(matches, value, candidate))
      entries.append(emitJump { .jumpIfTrue(matches, $0) })
      release(to: mark)
    }
    let fallback = emitJump { .jump($0) }
    controls.append(ControlEntry(kind: .switchStatement, labels: labels))
    for (position, clause) in clauses.enumerated() {
      if let entry = entries[position] { bind(entry, to: here) }
      if position == defaultPosition { bind(fallback, to: here) }
      guard case .switchCase(_, let consequent) = tree[clause].kind else { continue }
      for statement in tree[consequent] { try compileStatement(statement) }
    }
    if defaultPosition == nil { bind(fallback, to: here) }
    let entry = controls.removeLast()
    bind(entry.breakJumps, to: here)
  }

  mutating func compileTry(_ block: JSNodeID, _ handler: JSNodeID?, _ finalizer: JSNodeID?)
    throws(JSCompileError)
  {
    guard let finalizer else {
      try compileTryCatch(block, handler)
      return
    }
    let mark = nextRegister
    let state = FinallyState(completionKind: allocate(), completionValue: allocate())
    controls.append(ControlEntry(kind: .finally(state)))
    let start = here
    try compileTryCatch(block, handler)
    let end = here
    emit(.loadInteger(state.completionKind, 0))
    let fallIn = emitJump { .jump($0) }
    code.handlers.append(
      ExceptionHandler(
        start: start.position, end: end.position, handler: here, register: state.completionValue))
    emit(.loadInteger(state.completionKind, 1))
    guard case .finally(let finished) = controls.removeLast().kind else { return }
    bind(finished.entries + [fallIn], to: here)
    // A `finally` that completes normally keeps the completion value from
    // before it; one that breaks or continues out has its own, undefined
    // if empty.
    let before = completion.map { _ in allocate() }
    if let completion, let before {
      emit(.move(before, completion))
      emit(.loadUndefined(completion))
    }
    try compileStatement(finalizer)
    if let completion, let before { emit(.move(completion, before)) }
    emitFinallyDispatch(finished)
    release(to: mark)
  }

  private mutating func compileTryCatch(_ block: JSNodeID, _ handler: JSNodeID?)
    throws(JSCompileError)
  {
    guard let handler, case .catchClause(let parameter, let body) = tree[handler].kind else {
      try compileStatement(block)
      return
    }
    let mark = nextRegister
    let exception = allocate()
    let start = here
    catchingDepth += 1
    try compileStatement(block)
    catchingDepth -= 1
    let end = here
    let toEnd = emitJump { .jump($0) }
    let entry = here
    // The catch block's completion value is its own, undefined if empty.
    if let completion { emit(.loadUndefined(completion)) }
    let scopes = enterScopes(openedBy: handler)
    if let parameter { try bindPattern(parameter, from: exception, mode: .initialize) }
    try compileStatement(body)
    leaveScopes(scopes)
    bind(toEnd, to: here)
    code.handlers.append(
      ExceptionHandler(
        start: start.position, end: end.position, handler: entry, register: exception))
    release(to: mark)
  }
}
