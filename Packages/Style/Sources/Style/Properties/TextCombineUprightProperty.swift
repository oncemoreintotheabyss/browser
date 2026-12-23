import StyleOutput

/// `text-combine-upright`: `none | all | [ digits <integer [2,4]>? ]`,
/// [CSS Writing Modes 4, section 9.1](https://drafts.csswg.org/css-writing-modes-4/#text-combine-upright).
/// `none` and `all` are kept as keywords and `digits` as its integer, 2
/// when left out; a math function's integer is clamped to [2, 4]. Nothing
/// lays out vertical text yet; it is computed for `getComputedStyle()`.
enum TextCombineUprightProperty {
  static let definition = PropertyDefinition.longhand(.textCombineUpright) { cursor in
    if let keyword = ValueGrammar.keyword(&cursor, ["all", "none"]) { return keyword }
    guard cursor.consumeKeyword("digits") else { return nil }
    if cursor.isAtEnd { return .integer(2) }
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let count = cursor.consumeInteger() else { return nil }
    if (2...4).contains(count) { return .integer(count) }
    return isLiteral ? nil : .integer(min(max(count, 2), 4))
  }
}
