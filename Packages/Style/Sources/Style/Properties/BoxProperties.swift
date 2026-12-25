import StyleOutput

/// The properties that say what kind of box an element makes and how it is
/// positioned, apart from `display`.
enum BoxProperties {
  /// CSS Box Sizing 3, section 4.1.
  static let boxSizing = PropertyDefinition.keyword(
    .boxSizing, ValueGrammar.keywords(of: BoxSizing.self))

  /// CSS 2, section 9.5.2. (CSS Logical Properties 1 adds `inline-start`
  /// and `inline-end`, which are not supported.)
  static let clear = PropertyDefinition.keyword(.clear, ValueGrammar.keywords(of: Clear.self))

  /// CSS 2, section 9.5.1.
  static let float = PropertyDefinition.keyword(
    .float, ValueGrammar.keywords(of: FloatSide.self))

  /// CSS Color 4, section 3.3: `<opacity-value> = <number> | <percentage>`,
  /// kept as a number; it is clamped to [0, 1] when computed.
  static let opacity = PropertyDefinition.longhand(.opacity) { cursor in
    cursor.consumeNumberOrPercentage().map(SpecifiedValue.number)
  }

  /// CSS Overflow 3, section 3.1. `overlay` is a legacy alias of `auto`.
  static func overflowValue(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("overlay") { return .keyword("auto") }
    return ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: Overflow.self))
  }

  static let overflowX = PropertyDefinition.longhand(.overflowX, overflowValue)
  static let overflowY = PropertyDefinition.longhand(.overflowY, overflowValue)

  /// CSS Overflow 3, section 2.2: the flow-relative longhands of `overflow`.
  static let overflowBlock = PropertyDefinition.logical(.overflowBlock, overflowValue)
  static let overflowInline = PropertyDefinition.logical(.overflowInline, overflowValue)

  /// `overflow`: "sets the specified values of overflow-x and overflow-y in
  /// that order. If the second value is omitted, it is copied from the
  /// first."
  static let overflow = PropertyDefinition.pair(
    .physical(.overflowX), .physical(.overflowY), overflowValue)

  /// CSS Positioned Layout 3, section 2.
  static let position = PropertyDefinition.keyword(
    .position, ValueGrammar.keywords(of: Position.self))

  /// CSS 2, section 10.8.1: a keyword, a `<percentage>`, or a `<length>`.
  static let verticalAlign = PropertyDefinition.longhand(.verticalAlign) { cursor in
    ValueGrammar.keyword(
      &cursor,
      ["baseline", "bottom", "middle", "sub", "super", "text-bottom", "text-top", "top"]
    ) ?? ValueGrammar.lengthPercentage(&cursor)
  }

  /// CSS Display 3, section 4.
  static let visibility = PropertyDefinition.keyword(
    .visibility, ValueGrammar.keywords(of: Visibility.self))

  /// CSS 2, section 9.9.1: `auto | <integer>`.
  static let zIndex = PropertyDefinition.longhand(.zIndex) { cursor in
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    return cursor.consumeInteger().map(SpecifiedValue.integer)
  }
}
