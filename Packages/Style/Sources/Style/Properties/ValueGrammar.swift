import StyleOutput

/// Value grammars several properties share, each returning the specified
/// value or nil when the next component values do not match.
enum ValueGrammar {
  /// `<length-percentage>`, optionally limited to non-negative values.
  static func lengthPercentage(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeLength(allowsPercentage: true).map(SpecifiedValue.length)
  }

  static func nonNegativeLengthPercentage(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeLength(allowsPercentage: true, range: .nonNegative).map(SpecifiedValue.length)
  }

  /// `<length-percentage> | auto`: margins and insets.
  static func lengthPercentageOrAuto(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    return lengthPercentage(&cursor)
  }

  /// `width` and `height`: `auto | <length-percentage [0,∞]> | min-content
  /// | max-content | fit-content | stretch` (CSS Sizing 3, section 3.1).
  static func preferredSize(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    keyword(&cursor, ["auto", "fit-content", "max-content", "min-content", "stretch"])
      ?? nonNegativeLengthPercentage(&cursor)
  }

  /// `min-width` and `min-height`: the same keywords as `width` (CSS
  /// Sizing 3, section 3.2).
  static func minimumSize(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    preferredSize(&cursor)
  }

  /// `max-width` and `max-height`: `none` instead of `auto` (CSS Sizing 3,
  /// section 3.2).
  static func maximumSize(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    keyword(&cursor, ["fit-content", "max-content", "min-content", "none", "stretch"])
      ?? nonNegativeLengthPercentage(&cursor)
  }

  /// `<color>`.
  static func color(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeColor().map(SpecifiedValue.color)
  }

  /// `<integer [minimum,∞]>`: a written integer below `minimum` is
  /// invalid, and a math function's is clamped to it (CSS Values 4,
  /// section 10.12).
  static func integer(_ cursor: inout ValueCursor, atLeast minimum: Int) -> SpecifiedValue? {
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let integer = cursor.consumeInteger() else { return nil }
    if integer >= minimum { return .integer(integer) }
    return isLiteral ? nil : .integer(minimum)
  }

  /// One of `keywords`.
  static func keyword(_ cursor: inout ValueCursor, _ keywords: Set<String>) -> SpecifiedValue? {
    guard let keyword = cursor.nextKeyword, keywords.contains(keyword) else { return nil }
    _ = cursor.consume()
    return .keyword(keyword)
  }

  /// `<line-width>`: `<length [0,∞]> | thin | medium | thick` (CSS
  /// Backgrounds 3, section 3.3).
  static func lineWidth(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    keyword(&cursor, ["medium", "thick", "thin"])
      ?? cursor.consumeLength(allowsPercentage: false, range: .nonNegative).map(
        SpecifiedValue.length)
  }

  /// `<line-style>` (CSS Backgrounds 3, section 3.2).
  static func lineStyle(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    keyword(&cursor, keywords(of: LineStyle.self))
  }

  /// The CSS keywords of a keyword-only property's value type.
  static func keywords<Value: CaseIterable & RawRepresentable>(of _: Value.Type) -> Set<String>
  where Value.RawValue == String {
    Set(Value.allCases.map(\.rawValue))
  }
}
