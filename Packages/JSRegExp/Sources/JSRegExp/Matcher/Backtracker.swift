/// Runs a compiled program against an input: the MatchState of 22.2.2.1 is the position and the
/// slots, and each choice point remembers how to undo the slot writes made after it (a trail), so
/// backtracking is a pop and a rewind instead of a return through nested continuations.
struct Backtracker {
  /// A place to come back to when what follows fails.
  enum Choice {
    /// Continue at `address` from `position`.
    case resume(address: Int, position: Int, trailHeight: Int)
    /// A greedy run of single characters that can give one back: continue at `address` one character
    /// before `position`, as long as that is not before `floor`.
    case giveBack(address: Int, position: Int, floor: Int, isBackward: Bool, trailHeight: Int)
  }

  /// What one instruction did.
  enum Outcome {
    case next(Int)
    case failure
    case success
  }

  let program: [Instruction]
  let input: [UInt16]
  let isUnicodeMode: Bool
  let captureCount: Int
  let stepLimit: Int?

  /// Instructions run so far, against `stepLimit`.
  var steps = 0

  /// The captures, two slots per group (start and end, -1 when undefined), then where each group
  /// was opened, then each loop's count and the position its current iteration began.
  var slots: [Int]

  /// The old value of every slot write, newest last.
  var trail: [(slot: Int, value: Int)] = []

  var choices: [Choice] = []

  init(program: CompiledProgram, input: [UInt16], stepLimit: Int?) {
    self.program = program.instructions
    self.input = input
    isUnicodeMode = program.isUnicodeMode
    captureCount = program.captureCount
    self.stepLimit = stepLimit
    slots = []
    slots = Array(repeating: -1, count: loopStartSlot(program.loopCount))
  }

  // MARK: Slots

  func captureStartSlot(_ group: Int) -> Int { 2 * group }
  func captureEndSlot(_ group: Int) -> Int { 2 * group + 1 }
  func groupOpenSlot(_ group: Int) -> Int { 2 * (captureCount + 1) + group }
  func loopCountSlot(_ loop: Int) -> Int { 3 * (captureCount + 1) + 2 * loop }
  func loopStartSlot(_ loop: Int) -> Int { 3 * (captureCount + 1) + 2 * loop + 1 }

  /// Writes a slot, remembering its old value for backtracking.
  mutating func set(_ slot: Int, _ value: Int) {
    trail.append((slot, slots[slot]))
    slots[slot] = value
  }

  /// Undoes every slot write made since the trail was `height` long.
  mutating func unwind(to height: Int) {
    while trail.count > height {
      let (slot, value) = trail.removeLast()
      slots[slot] = value
    }
  }

  /// Counts one step, and stops the match if the embedder's limit is reached.
  mutating func countStep() throws(JSRegExpStepLimitExceeded) {
    steps += 1
    if let stepLimit, steps > stepLimit {
      throw JSRegExpStepLimitExceeded(stepLimit: stepLimit)
    }
  }

  // MARK: Running

  /// Tries the pattern with the input's end index at `start`. Returns the capture ranges, the
  /// whole match first, or nil if the pattern does not match there.
  mutating func match(at start: Int) throws(JSRegExpStepLimitExceeded) -> [Range<Int>?]? {
    for index in slots.indices { slots[index] = -1 }
    trail.removeAll(keepingCapacity: true)
    choices.removeAll(keepingCapacity: true)
    var position = start
    guard try run(from: 0, position: &position) else { return nil }
    var captures: [Range<Int>?] = [start..<position]
    for group in stride(from: 1, through: captureCount, by: 1) {
      let lower = slots[captureStartSlot(group)]
      let upper = slots[captureEndSlot(group)]
      captures.append(lower < 0 ? nil : lower..<upper)
    }
    return captures
  }

  /// Runs from `start` until a `succeed`, backtracking only into choices made during this run.
  /// On success the run's choices are dropped: a lookaround is not backtracked into.
  mutating func run(from start: Int, position: inout Int) throws(JSRegExpStepLimitExceeded) -> Bool
  {
    let base = choices.count
    var address = start
    while true {
      try countStep()
      switch try execute(address, position: &position) {
      case .next(let next):
        address = next
      case .success:
        choices.removeSubrange(base...)
        return true
      case .failure:
        guard let resumption = backtrack(above: base) else { return false }
        (address, position) = resumption
      }
    }
  }

  /// Takes the newest choice made above `base`, and where to continue from.
  private mutating func backtrack(above base: Int) -> (address: Int, position: Int)? {
    guard choices.count > base else { return nil }
    switch choices.removeLast() {
    case .resume(let address, let position, let trailHeight):
      unwind(to: trailHeight)
      return (address, position)
    case .giveBack(let address, let position, let floor, let isBackward, let trailHeight):
      unwind(to: trailHeight)
      let previous = read(at: position, isBackward: !isBackward)?.next ?? floor
      if previous != floor {
        choices.append(
          .giveBack(
            address: address, position: previous, floor: floor, isBackward: isBackward,
            trailHeight: trailHeight))
      }
      return (address, previous)
    }
  }

  // MARK: Reading characters

  /// The character after `position` (or before it, backward) and the position past it. With `u`
  /// or `v` a surrogate pair is one character.
  func read(at position: Int, isBackward: Bool) -> (character: UInt32, next: Int)? {
    isBackward ? readBackward(at: position) : readForward(at: position)
  }

  private func readForward(at position: Int) -> (character: UInt32, next: Int)? {
    guard position < input.count else { return nil }
    let unit = UInt32(input[position])
    if isUnicodeMode, (0xD800...0xDBFF).contains(unit), position + 1 < input.count {
      let trailing = UInt32(input[position + 1])
      if (0xDC00...0xDFFF).contains(trailing) {
        return (0x10000 + ((unit - 0xD800) << 10) + (trailing - 0xDC00), position + 2)
      }
    }
    return (unit, position + 1)
  }

  private func readBackward(at position: Int) -> (character: UInt32, next: Int)? {
    guard position > 0 else { return nil }
    let unit = UInt32(input[position - 1])
    if isUnicodeMode, (0xDC00...0xDFFF).contains(unit), position >= 2 {
      let leading = UInt32(input[position - 2])
      if (0xD800...0xDBFF).contains(leading) {
        return (0x10000 + ((leading - 0xD800) << 10) + (unit - 0xDC00), position - 2)
      }
    }
    return (unit, position - 1)
  }
}
