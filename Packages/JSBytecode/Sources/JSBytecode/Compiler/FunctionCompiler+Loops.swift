import JSParser

/// Loops and labeled statements (14.7, 14.13).
extension FunctionCompiler {
  /// Starts a loop: takes the labels written before it.
  mutating func pushLoop() {
    controls.append(ControlEntry(kind: .loop, labels: pendingLabels))
    pendingLabels = []
  }

  /// Ends a loop, sending its `continue`s to `continueTarget` and its
  /// `break`s here.
  mutating func popLoop(continueTarget: Label) {
    let entry = controls.removeLast()
    bind(entry.continueJumps, to: continueTarget)
    bind(entry.breakJumps, to: here)
  }

  mutating func compileWhile(_ test: JSNodeID, _ body: JSNodeID) throws(JSCompileError) {
    pushLoop()
    let top = here
    let mark = nextRegister
    let condition = try compileOperand(test)
    let exit = emitJump { .jumpIfFalse(condition, $0) }
    release(to: mark)
    try compileStatement(body)
    emit(.jump(top))
    bind(exit, to: here)
    popLoop(continueTarget: top)
  }

  mutating func compileDoWhile(_ body: JSNodeID, _ test: JSNodeID) throws(JSCompileError) {
    pushLoop()
    let top = here
    try compileStatement(body)
    let next = here
    let mark = nextRegister
    let condition = try compileOperand(test)
    emit(.jumpIfTrue(condition, top))
    release(to: mark)
    popLoop(continueTarget: next)
  }

  /// A `for` loop. With a `let` head whose bindings are captured, each
  /// iteration gets a copy of the environment
  /// (CreatePerIterationEnvironment).
  mutating func compileFor(
    _ node: JSNodeID,
    _ initializer: JSNodeID?,
    _ test: JSNodeID?,
    _ update: JSNodeID?,
    _ body: JSNodeID
  ) throws(JSCompileError) {
    let labels = pendingLabels
    let scopes = enterScopes(openedBy: node)
    pendingLabels = labels
    if let initializer, isUsingDeclaration(initializer) {
      // The head's resources are disposed when the whole loop ends.
      try compileDisposing { compiler throws(JSCompileError) in
        try compiler.compileForLoop(scopes, initializer, test, update, body)
      }
    } else {
      try compileForLoop(scopes, initializer, test, update, body)
    }
    leaveScopes(scopes)
  }

  /// A `for` loop inside the scopes of its head, which `scopes` marks the
  /// start of.
  private mutating func compileForLoop(
    _ scopes: ScopeMark,
    _ initializer: JSNodeID?,
    _ test: JSNodeID?,
    _ update: JSNodeID?,
    _ body: JSNodeID
  ) throws(JSCompileError) {
    if let initializer {
      if case .variableDeclaration(let kind, let declarations) = tree[initializer].kind {
        try compileVariableDeclaration(kind, declarations)
      } else {
        try compileDiscarded(initializer)
      }
    }
    let perIteration = openEnvironments.count > scopes.openEnvironmentCount
    let environment = openEnvironments.last?.register
    if perIteration, let environment { emit(.copyEnvironment(environment)) }
    pushLoop()
    let top = here
    var exit: Int?
    if let test {
      let mark = nextRegister
      let condition = try compileOperand(test)
      exit = emitJump { .jumpIfFalse(condition, $0) }
      release(to: mark)
    }
    try compileStatement(body)
    let next = here
    if perIteration, let environment { emit(.copyEnvironment(environment)) }
    if let update { try compileDiscarded(update) }
    emit(.jump(top))
    if let exit { bind(exit, to: here) }
    popLoop(continueTarget: next)
  }

  mutating func compileLabeled(_ label: JSNodeID, _ body: JSNodeID) throws(JSCompileError) {
    if case .identifier(let name) = tree[label].kind { pendingLabels.append(name) }
    var inner = body
    while case .labeledStatement(let nextLabel, let nextBody) = tree[inner].kind {
      if case .identifier(let name) = tree[nextLabel].kind { pendingLabels.append(name) }
      inner = nextBody
    }
    if isLoop(inner) {
      try compileStatement(inner)
      return
    }
    controls.append(ControlEntry(kind: .labeledBlock, labels: pendingLabels))
    pendingLabels = []
    if case .functionDeclaration = tree[inner].kind {} else { try compileStatement(inner) }
    let entry = controls.removeLast()
    bind(entry.breakJumps, to: here)
  }

  /// Makes a fresh environment for the scope of a `for-in` or `for-of` head
  /// at the start of an iteration, if it has one.
  mutating func renewEnvironment(since mark: ScopeMark) {
    guard openEnvironments.count > mark.openEnvironmentCount else { return }
    let open = openEnvironments[openEnvironments.count - 1]
    let parent =
      openEnvironments.count >= 2
      ? openEnvironments[openEnvironments.count - 2].register : currentClosureEnvironment()
    emit(.createEnvironment(open.register, parent, UInt16(unit.slotCount(of: open.scope))))
  }

  private mutating func currentClosureEnvironment() -> Register {
    usesClosureEnvironment = true
    return closureEnvironment
  }

  /// The left side of a `for-in` or `for-of`: a declaration or an
  /// assignment target, given the iteration's value.
  mutating func bindForHead(_ left: JSNodeID, from value: Register) throws(JSCompileError) {
    guard case .variableDeclaration(let kind, let declarations) = tree[left].kind else {
      try bindPattern(left, from: value, mode: .assign)
      return
    }
    guard let declarator = tree[declarations].first,
      case .variableDeclarator(let target, _) = tree[declarator].kind
    else { return }
    if kind == .using {
      guard let capability = disposeCapabilities.last else {
        throw error("A using declaration outside a statement list", at: left)
      }
      emit(.addDisposableResource(capability, value))
    }
    try bindPattern(target, from: value, mode: kind == .var ? .assign : .initialize)
  }
}
