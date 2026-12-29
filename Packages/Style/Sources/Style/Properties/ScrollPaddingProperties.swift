import StyleOutput

/// `scroll-padding` and its longhands, physical and flow-relative: the
/// insets of a scroll container's snapport:
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-padding).
/// Each longhand is `auto | <length-percentage [0,∞]>`, initially `auto`,
/// not inherited; the flow-relative ones map onto the physical ones.
/// Nothing snaps yet.
enum ScrollPaddingProperties {
  /// `[ auto | <length-percentage [0,∞]> ]{1,4}`.
  static let scrollPadding = PropertyDefinition.sides(
    .scrollPaddingTop, .scrollPaddingRight, .scrollPaddingBottom, .scrollPaddingLeft, value)

  /// `[ auto | <length-percentage [0,∞]> ]{1,2}`.
  static let scrollPaddingBlock = SpacingProperties.blockPair(
    LogicalProperty.scrollPadding, value)

  /// `[ auto | <length-percentage [0,∞]> ]{1,2}`.
  static let scrollPaddingInline = SpacingProperties.inlinePair(
    LogicalProperty.scrollPadding, value)

  /// The longhand of a physical side.
  static func physical(_ property: StyleProperty) -> PropertyDefinition {
    .longhand(property, value)
  }

  /// The longhand of a flow-relative side.
  static func logical(_ side: LogicalSide) -> PropertyDefinition {
    .logical(.scrollPadding(side), value)
  }

  /// `auto | <length-percentage [0,∞]>`.
  static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    return ValueGrammar.nonNegativeLengthPercentage(&cursor)
  }
}
