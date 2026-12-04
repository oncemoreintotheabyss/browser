/// Turns a pattern tree into instructions, following CompilePattern, CompileSubpattern,
/// CompileAtom, and CompileAssertion (22.2.2.2 to 22.2.2.7) with the flags each part is under.
struct ProgramCompiler {
  private let pattern: JSRegExpPattern
  var instructions: [Instruction] = []
  private(set) var loopCount = 0

  init(pattern: JSRegExpPattern) {
    self.pattern = pattern
  }

  /// The program for the whole pattern, forward, ending in `succeed`.
  mutating func compile() {
    emit(pattern.root, flags: pattern.flags, isBackward: false)
    instructions.append(.succeed)
  }

  /// CompileSubpattern of `node`. Backward, the terms of an alternative are matched right to left
  /// (MatchSequence).
  private mutating func emit(_ node: JSRegExpNode, flags: JSRegExpFlags, isBackward: Bool) {
    switch node {
    case .disjunction(let alternatives):
      emitAlternatives(alternatives.count) { compiler, index in
        compiler.emit(alternatives[index], flags: flags, isBackward: isBackward)
      }
    case .alternative(let terms):
      for term in isBackward ? terms.reversed() : terms {
        emit(term, flags: flags, isBackward: isBackward)
      }
    case .assertion(let assertion): instructions.append(.assertion(test(assertion, flags: flags)))
    case .lookaround(let kind, let body): emitLookaround(kind, body: body, flags: flags)
    case .quantified(let atom, let quantifier):
      emitQuantified(atom, quantifier, flags: flags, isBackward: isBackward)
    case .character, .dot, .characterClass, .classEscape:
      emitCharacterSet(node, flags: flags, isBackward: isBackward)
    case .capturingGroup(let group):
      instructions.append(.groupOpen(group.index))
      emit(group.body, flags: flags, isBackward: isBackward)
      instructions.append(.groupClose(group.index))
    case .group(let modifiers, let body):
      emit(body, flags: modifiers.applied(to: flags), isBackward: isBackward)
    case .backreference(let reference):
      let groups =
        switch reference {
        case .numbered(let number): [number]
        case .named(let name): pattern.groupIndices(named: name)
        }
      instructions.append(
        .backreference(
          groups: groups, caseMode: CharacterTest.CaseMode(flags: flags), isBackward: isBackward))
    }
  }

  /// MatchTwoAlternatives, folded over `count` alternatives that `emitAlternative` emits.
  mutating func emitAlternatives(
    _ count: Int, emitAlternative: (inout ProgramCompiler, Int) -> Void
  ) {
    var jumpsToEnd: [Int] = []
    for index in 0..<count {
      let split = instructions.count
      let isLast = index == count - 1
      if !isLast { instructions.append(.succeed) }
      emitAlternative(&self, index)
      if !isLast {
        jumpsToEnd.append(instructions.count)
        instructions.append(.succeed)
        instructions[split] = .split(preferred: split + 1, alternative: instructions.count)
      }
    }
    for jump in jumpsToEnd {
      instructions[jump] = .jump(instructions.count)
    }
  }

  /// CompileAssertion for a lookaround: its body runs in its own direction and ends in `succeed`.
  private mutating func emitLookaround(
    _ kind: JSRegExpLookaround, body: JSRegExpNode, flags: JSRegExpFlags
  ) {
    let start = instructions.count
    instructions.append(.succeed)
    emit(body, flags: flags, isBackward: kind.isBackward)
    instructions.append(.succeed)
    instructions[start] = .lookaround(kind, end: instructions.count)
  }

  /// RepeatMatcher (22.2.2.3.1) as a loop with a counter and the position each iteration began.
  private mutating func emitQuantified(
    _ atom: JSRegExpNode, _ quantifier: JSRegExpQuantifier, flags: JSRegExpFlags, isBackward: Bool
  ) {
    guard quantifier.maximum != 0 else { return }
    let (minimum, maximum) = (quantifier.minimum, quantifier.maximum)
    if quantifier.isGreedy, let test = singleCharacterTest(atom, flags: flags) {
      instructions.append(
        .greedyCharacters(test, minimum: minimum, maximum: maximum, isBackward: isBackward))
      return
    }
    let loop = loopCount
    loopCount += 1
    instructions.append(.repeatStart(loop: loop))
    let check = instructions.count
    instructions.append(.succeed)
    instructions.append(.repeatIteration(loop: loop, clearing: atom.captureRange))
    emit(atom, flags: flags, isBackward: isBackward)
    instructions.append(.repeatEnd(loop: loop, minimum: minimum, check: check))
    instructions[check] = .repeatCheck(
      loop: loop, minimum: minimum, maximum: maximum, isGreedy: quantifier.isGreedy,
      exit: instructions.count)
  }
}
