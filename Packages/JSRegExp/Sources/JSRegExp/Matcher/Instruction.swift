/// One step of a compiled pattern. The matcher runs a list of these with a program counter and
/// backtracks through choice points, which is the spec's continuation-passing matchers (22.2.2)
/// turned inside out so that a long input does not need a deep stack.
enum Instruction: Sendable {
  /// CharacterSetMatcher: read one character, forward or backward, and test it.
  case character(CharacterTest, isBackward: Bool)

  /// A quantified single-character atom, greedy: read as many characters as the test and the
  /// maximum allow, then give them back one at a time on backtracking. Equivalent to RepeatMatcher
  /// for an atom that always reads exactly one character and has no groups.
  case greedyCharacters(CharacterTest, minimum: Int, maximum: Int?, isBackward: Bool)

  /// An Assertion other than a lookaround.
  case assertion(AssertionTest)

  /// BackreferenceMatcher with the groups the reference may name.
  case backreference(groups: [Int], caseMode: CharacterTest.CaseMode, isBackward: Bool)

  /// Try `preferred` first; on failure come back and try `alternative`.
  case split(preferred: Int, alternative: Int)

  case jump(Int)

  /// The start of capturing group `group`: remember where it began.
  case groupOpen(Int)

  /// The end of capturing group `group`: set its capture to the range since `groupOpen`.
  case groupClose(Int)

  /// RepeatMatcher's entry: no iterations yet.
  case repeatStart(loop: Int)

  /// RepeatMatcher's choice: whether to stop, or match the atom once more, and in which order.
  case repeatCheck(loop: Int, minimum: Int, maximum: Int?, isGreedy: Bool, exit: Int)

  /// The start of one iteration: remember the position and clear the atom's captures.
  case repeatIteration(loop: Int, clearing: ClosedRange<Int>?)

  /// The end of one iteration: fail if it matched nothing once the minimum is met, else count it
  /// and go back to `check`.
  case repeatEnd(loop: Int, minimum: Int, check: Int)

  /// A lookaround whose body runs from the next instruction to a `succeed`; the program continues
  /// at `end`.
  case lookaround(JSRegExpLookaround, end: Int)

  /// The end of the pattern or of a lookaround body.
  case succeed
}
