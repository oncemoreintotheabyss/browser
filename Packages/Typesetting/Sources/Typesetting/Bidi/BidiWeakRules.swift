/// Rules W1 to W7: resolves the weak types (numbers, their separators and
/// terminators, and nonspacing marks) of one isolating run sequence.
struct BidiWeakRules {
  /// The types of the sequence's characters, in order.
  private(set) var types: [BidiClass]

  /// sos.
  let startDirection: BidiClass

  init(types: [BidiClass], startDirection: BidiClass) {
    self.types = types
    self.startDirection = startDirection
    resolveNonspacingMarks()
    resolveNumbersAfterArabicLetters()
    resolveSeparators()
    resolveTerminators()
    resolveNumbersAfterLeftToRight()
  }

  /// W1: a nonspacing mark takes the type of what it sits on. After an
  /// isolate initiator or PDI it has nothing to sit on and becomes ON.
  private mutating func resolveNonspacingMarks() {
    var previous = startDirection
    for index in types.indices {
      if types[index] == .nonspacingMark {
        let isAfterIsolate = previous.isIsolateInitiator || previous == .popDirectionalIsolate
        types[index] = isAfterIsolate ? .otherNeutral : previous
      }
      previous = types[index]
    }
  }

  /// W2: a European number after an Arabic letter is an Arabic number.
  /// W3: then Arabic letters are R.
  private mutating func resolveNumbersAfterArabicLetters() {
    var lastStrong = startDirection
    for index in types.indices {
      switch types[index] {
      case .arabicLetter, .leftToRight, .rightToLeft: lastStrong = types[index]
      case .europeanNumber where lastStrong == .arabicLetter: types[index] = .arabicNumber
      default: break
      }
    }
    for index in types.indices where types[index] == .arabicLetter {
      types[index] = .rightToLeft
    }
  }

  /// W4: one separator between two numbers of the same kind joins them.
  private mutating func resolveSeparators() {
    guard types.count >= 3 else { return }

    for index in 1..<(types.count - 1) {
      let before = types[index - 1]
      let after = types[index + 1]
      guard before == after else { continue }

      if types[index] == .europeanSeparator, before == .europeanNumber {
        types[index] = .europeanNumber
      } else if types[index] == .commonSeparator,
        before == .europeanNumber || before == .arabicNumber
      {
        types[index] = before
      }
    }
  }

  /// W5: terminators next to a European number join it.
  /// W6: separators and terminators left over are neutral.
  private mutating func resolveTerminators() {
    var index = 0
    while index < types.count {
      guard types[index] == .europeanTerminator else {
        index += 1
        continue
      }
      var end = index
      while end < types.count, types[end] == .europeanTerminator {
        end += 1
      }
      let isAfterNumber = index > 0 && types[index - 1] == .europeanNumber
      let isBeforeNumber = end < types.count && types[end] == .europeanNumber
      if isAfterNumber || isBeforeNumber {
        types.replaceSubrange(index..<end, with: repeatElement(.europeanNumber, count: end - index))
      }
      index = end
    }
    for index in types.indices {
      switch types[index] {
      case .commonSeparator, .europeanSeparator, .europeanTerminator: types[index] = .otherNeutral
      default: break
      }
    }
  }

  /// W7: a European number in left-to-right text is just L.
  private mutating func resolveNumbersAfterLeftToRight() {
    var lastStrong = startDirection
    for index in types.indices {
      switch types[index] {
      case .leftToRight, .rightToLeft: lastStrong = types[index]
      case .europeanNumber where lastStrong == .leftToRight: types[index] = .leftToRight
      default: break
      }
    }
  }
}
