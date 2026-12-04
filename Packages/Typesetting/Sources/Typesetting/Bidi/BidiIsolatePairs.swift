/// Which isolate initiator matches which PDI: definition BD9.
///
/// Matching is by nesting alone, like brackets, and does not depend on
/// embedding levels.
struct BidiIsolatePairs {
  /// For an isolate initiator, the index of its matching PDI.
  private(set) var matchingPop: [Int: Int] = [:]

  /// For a PDI, the index of its matching isolate initiator.
  private(set) var matchingInitiator: [Int: Int] = [:]

  init(classes: [BidiClass]) {
    var open: [Int] = []
    for (index, bidiClass) in classes.enumerated() {
      if bidiClass.isIsolateInitiator {
        open.append(index)
      } else if bidiClass == .popDirectionalIsolate, let initiator = open.popLast() {
        matchingPop[initiator] = index
        matchingInitiator[index] = initiator
      }
    }
  }

  /// The embedding level the first strong character in a range asks for:
  /// rules P2 and P3. Isolated text is skipped. Nil when there is no strong
  /// character.
  func firstStrongLevel(in range: Range<Int>, classes: [BidiClass]) -> UInt8? {
    var index = range.lowerBound
    while index < range.upperBound {
      switch classes[index] {
      case .leftToRight: return 0
      case .arabicLetter, .rightToLeft: return 1
      case .firstStrongIsolate, .leftToRightIsolate, .rightToLeftIsolate:
        guard let pop = matchingPop[index] else { return nil }

        index = pop
      default: break
      }
      index += 1
    }
    return nil
  }
}
