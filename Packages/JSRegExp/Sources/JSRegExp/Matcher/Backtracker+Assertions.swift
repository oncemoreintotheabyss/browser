/// Assertions (22.2.2.4) and BackreferenceMatcher (22.2.2.7.2).
extension Backtracker {
  /// Whether `^`, `$`, `\b`, or `\B` holds at `position`.
  func holds(_ assertion: AssertionTest, at position: Int) -> Bool {
    switch assertion {
    case .start(let isMultiline):
      guard position > 0 else { return true }
      return isMultiline && CharacterClasses.lineTerminators.contains(UInt32(input[position - 1]))
    case .end(let isMultiline):
      guard position < input.count else { return true }
      return isMultiline && CharacterClasses.lineTerminators.contains(UInt32(input[position]))
    case .wordBoundary(let isNegated, let wordCharacters):
      let before = read(at: position, isBackward: true).map { wordCharacters.contains($0.0) }
      let after = read(at: position, isBackward: false).map { wordCharacters.contains($0.0) }
      return ((before ?? false) != (after ?? false)) != isNegated
    }
  }

  /// Matches the text of the first group in `groups` that has captured something; succeeds without
  /// reading if none has. Backward, the text must end at `position`.
  mutating func matchBackreference(
    groups: [Int], caseMode: CharacterTest.CaseMode, isBackward: Bool, address: Int,
    position: inout Int
  ) -> Outcome {
    guard let group = groups.first(where: { slots[captureStartSlot($0)] >= 0 }) else {
      return .next(address + 1)
    }
    let captured = slots[captureStartSlot(group)]..<slots[captureEndSlot(group)]
    let start = isBackward ? position - captured.count : position
    guard start >= 0, start + captured.count <= input.count,
      isCharacterBoundary(start), isCharacterBoundary(start + captured.count),
      textMatches(captured, at: start, caseMode: caseMode)
    else { return .failure }
    position = isBackward ? start : start + captured.count
    return .next(address + 1)
  }

  /// Whether `position` is between two characters: with `u` or `v` the input is code points, so
  /// not between the halves of a surrogate pair.
  private func isCharacterBoundary(_ position: Int) -> Bool {
    guard isUnicodeMode, position > 0, position < input.count else { return true }
    let isLeading = (0xD800...0xDBFF).contains(input[position - 1])
    return !(isLeading && (0xDC00...0xDFFF).contains(input[position]))
  }

  /// Whether the input at `start` is the text of `captured`, character by character after
  /// Canonicalize.
  private func textMatches(
    _ captured: Range<Int>, at start: Int, caseMode: CharacterTest.CaseMode
  ) -> Bool {
    if case .exact = caseMode {
      return input[captured].elementsEqual(input[start..<(start + captured.count)])
    }
    var capturedPosition = captured.lowerBound
    var position = start
    while capturedPosition < captured.upperBound {
      guard let (expected, nextCaptured) = read(at: capturedPosition, isBackward: false),
        let (actual, next) = read(at: position, isBackward: false),
        caseMode.canonicalize(expected) == caseMode.canonicalize(actual),
        next - position == nextCaptured - capturedPosition
      else { return false }
      capturedPosition = nextCaptured
      position = next
    }
    return true
  }
}
