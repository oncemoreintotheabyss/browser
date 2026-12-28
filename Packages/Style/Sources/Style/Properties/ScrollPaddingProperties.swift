/// `scroll-padding` and its longhands, physical and flow-relative: the
/// insets of a scroll container's snapport:
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-padding).
/// Each longhand is `auto | <length-percentage [0,∞]>`, initially `auto`,
/// not inherited. Nothing snaps yet, and `StyleOutput` does not carry them.
enum ScrollPaddingProperties {
  /// The longhand of a side: `top`, `right`, `bottom`, `left`,
  /// `block-start`, `block-end`, `inline-start`, or `inline-end`.
  static func longhand(_ side: String) -> PropertyID {
    .uncarried(UncarriedProperty(name: "scroll-padding-\(side)", isInherited: false))
  }

  static func definition(_ side: String) -> PropertyDefinition {
    PropertyDefinition(longhands: [longhand(side)]) { cursor in
      value(&cursor).map { [.specified($0)] }
    }
  }

  /// `[ auto | <length-percentage [0,∞]> ]{1,4}`.
  static let scrollPadding = PropertyDefinition.sides(
    ["top", "right", "bottom", "left"].map(longhand), value)

  /// `[ auto | <length-percentage [0,∞]> ]{1,2}`.
  static let scrollPaddingBlock = PropertyDefinition.pair(
    longhand("block-start"), longhand("block-end"), value)

  /// `[ auto | <length-percentage [0,∞]> ]{1,2}`.
  static let scrollPaddingInline = PropertyDefinition.pair(
    longhand("inline-start"), longhand("inline-end"), value)

  private static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    return ValueGrammar.nonNegativeLengthPercentage(&cursor)
  }
}
