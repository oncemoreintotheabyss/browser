import StyleOutput

/// `scroll-margin` and its longhands, physical and flow-relative: the
/// outsets of a box's snap area:
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-margin).
/// Each longhand is `<length>`, initially 0, not inherited; the
/// flow-relative ones map onto the physical ones. Nothing snaps yet.
enum ScrollMarginProperties {
  /// `<length>{1,4}`.
  static let scrollMargin = PropertyDefinition.sides(
    .scrollMarginTop, .scrollMarginRight, .scrollMarginBottom, .scrollMarginLeft, value)

  /// `<length>{1,2}`.
  static let scrollMarginBlock = SpacingProperties.blockPair(LogicalProperty.scrollMargin, value)

  /// `<length>{1,2}`.
  static let scrollMarginInline = SpacingProperties.inlinePair(
    LogicalProperty.scrollMargin, value)

  /// The longhand of a physical side.
  static func physical(_ property: StyleProperty) -> PropertyDefinition {
    .longhand(property, value)
  }

  /// The longhand of a flow-relative side.
  static func logical(_ side: LogicalSide) -> PropertyDefinition {
    .logical(.scrollMargin(side), value)
  }

  /// `<length>`.
  static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeLength(allowsPercentage: false).map(SpecifiedValue.length)
  }
}
