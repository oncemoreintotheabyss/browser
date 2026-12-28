/// `scroll-margin` and its longhands, physical and flow-relative: the
/// outsets of a box's snap area:
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-margin).
/// Each longhand is `<length>`, initially 0, not inherited. Nothing snaps
/// yet, and `StyleOutput` does not carry them.
enum ScrollMarginProperties {
  /// The longhand of a side: `top`, `right`, `bottom`, `left`,
  /// `block-start`, `block-end`, `inline-start`, or `inline-end`.
  static func longhand(_ side: String) -> PropertyID {
    .uncarried(UncarriedProperty(name: "scroll-margin-\(side)", isInherited: false))
  }

  static func definition(_ side: String) -> PropertyDefinition {
    PropertyDefinition(longhands: [longhand(side)]) { cursor in
      value(&cursor).map { [.specified($0)] }
    }
  }

  /// `<length>{1,4}`.
  static let scrollMargin = PropertyDefinition.sides(
    ["top", "right", "bottom", "left"].map(longhand), value)

  /// `<length>{1,2}`.
  static let scrollMarginBlock = PropertyDefinition.pair(
    longhand("block-start"), longhand("block-end"), value)

  /// `<length>{1,2}`.
  static let scrollMarginInline = PropertyDefinition.pair(
    longhand("inline-start"), longhand("inline-end"), value)

  private static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeLength(allowsPercentage: false).map(SpecifiedValue.length)
  }
}
