/// MayContainStrings (22.2.1.8): whether a class with [UnicodeSetsMode] may match a string that is
/// not one character, which a negated class or `\P{...}` may not.
extension JSRegExpCharacterClass {
  /// MayContainStrings of the ClassContents, whatever the class's negation.
  var contentsMayContainStrings: Bool {
    switch operation {
    case .union: operands.contains(where: \.mayContainStrings)
    case .intersection: operands.allSatisfy(\.mayContainStrings)
    case .subtraction: operands.first?.mayContainStrings ?? false
    }
  }
}

extension JSRegExpClassOperand {
  /// MayContainStrings of a ClassSetOperand or ClassSetRange.
  var mayContainStrings: Bool {
    switch self {
    case .character, .range: false
    case .escape(.property(.ofStrings)): true
    case .escape: false
    case .nestedClass(let nested): !nested.isNegated && nested.contentsMayContainStrings
    case .strings(let strings): strings.contains { $0.count != 1 }
    }
  }
}
