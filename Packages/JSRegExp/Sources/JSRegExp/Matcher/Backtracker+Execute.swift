/// What each instruction does. An address is an index into the program.
extension Backtracker {
  mutating func execute(
    _ address: Int, position: inout Int
  ) throws(JSRegExpStepLimitExceeded) -> Outcome {
    switch program[address] {
    case .character(let test, let isBackward):
      guard let (character, next) = read(at: position, isBackward: isBackward),
        test.matches(character)
      else { return .failure }
      position = next
      return .next(address + 1)
    case .greedyCharacters(let test, let minimum, let maximum, let isBackward):
      return try matchGreedily(
        test, bounds: (minimum, maximum), isBackward: isBackward, address: address,
        position: &position)
    case .assertion(let assertion):
      return holds(assertion, at: position) ? .next(address + 1) : .failure
    case .backreference(let groups, let caseMode, let isBackward):
      return matchBackreference(
        groups: groups, caseMode: caseMode, isBackward: isBackward, address: address,
        position: &position)
    case .split(let preferred, let alternative):
      choices.append(.resume(address: alternative, position: position, trailHeight: trail.count))
      return .next(preferred)
    case .jump(let target):
      return .next(target)
    case .groupOpen(let group):
      set(groupOpenSlot(group), position)
      return .next(address + 1)
    case .groupClose(let group):
      let opened = slots[groupOpenSlot(group)]
      set(captureStartSlot(group), min(opened, position))
      set(captureEndSlot(group), max(opened, position))
      return .next(address + 1)
    case .repeatStart, .repeatCheck, .repeatIteration, .repeatEnd:
      return repeatStep(address, position: position)
    case .lookaround(let kind, let end):
      return try lookaround(kind, end: end, address: address, position: position)
    case .succeed:
      return .success
    }
  }

  /// A greedy run of single characters, with one choice point that gives them back.
  private mutating func matchGreedily(
    _ test: CharacterTest, bounds: (minimum: Int, maximum: Int?), isBackward: Bool, address: Int,
    position: inout Int
  ) throws(JSRegExpStepLimitExceeded) -> Outcome {
    var count = 0
    var current = position
    var floor = bounds.minimum == 0 ? position : nil
    while bounds.maximum.map({ count < $0 }) ?? true,
      let (character, next) = read(at: current, isBackward: isBackward), test.matches(character)
    {
      try countStep()
      current = next
      count += 1
      if count == bounds.minimum { floor = current }
    }
    guard let floor else { return .failure }
    if current != floor {
      choices.append(
        .giveBack(
          address: address + 1, position: current, floor: floor, isBackward: isBackward,
          trailHeight: trail.count))
    }
    position = current
    return .next(address + 1)
  }

  /// The steps of RepeatMatcher (22.2.2.3.1).
  private mutating func repeatStep(_ address: Int, position: Int) -> Outcome {
    switch program[address] {
    case .repeatStart(let loop):
      set(loopCountSlot(loop), 0)
      return .next(address + 1)
    case .repeatCheck(let loop, let minimum, let maximum, let isGreedy, let exit):
      let count = slots[loopCountSlot(loop)]
      if let maximum, count >= maximum { return .next(exit) }
      if count < minimum { return .next(address + 1) }
      let other = isGreedy ? exit : address + 1
      choices.append(.resume(address: other, position: position, trailHeight: trail.count))
      return .next(isGreedy ? address + 1 : exit)
    case .repeatIteration(let loop, let clearing):
      set(loopStartSlot(loop), position)
      for group in clearing.map(Array.init) ?? [] {
        set(captureStartSlot(group), -1)
        set(captureEndSlot(group), -1)
      }
      return .next(address + 1)
    case .repeatEnd(let loop, let minimum, let check):
      let count = slots[loopCountSlot(loop)]
      if count >= minimum && position == slots[loopStartSlot(loop)] { return .failure }
      set(loopCountSlot(loop), count + 1)
      return .next(check)
    default:
      preconditionFailure("Not a repeat instruction")
    }
  }

  /// A lookaround (22.2.2.4): its body runs to its own `succeed` and is never backtracked into. A
  /// positive one keeps the body's captures; a negative one keeps none.
  private mutating func lookaround(
    _ kind: JSRegExpLookaround, end: Int, address: Int, position: Int
  ) throws(JSRegExpStepLimitExceeded) -> Outcome {
    let trailHeight = trail.count
    var bodyPosition = position
    let matched = try run(from: address + 1, position: &bodyPosition)
    if kind.isNegative || !matched {
      unwind(to: trailHeight)
    }
    return matched != kind.isNegative ? .next(end) : .failure
  }
}
