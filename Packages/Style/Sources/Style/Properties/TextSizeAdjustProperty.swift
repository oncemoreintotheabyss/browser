/// `text-size-adjust`: `auto | none | <percentage [0,∞]>`, initially
/// `auto`, inherited; how much a mobile browser may inflate text:
/// [CSS Mobile Text Size Adjustment 1](https://drafts.csswg.org/css-size-adjust-1/#text-size-adjust).
/// Nothing inflates text yet, and `StyleOutput` does not carry it.
enum TextSizeAdjustProperty {
  static let property = UncarriedProperty(name: "text-size-adjust", isInherited: true)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    if let keyword = ValueGrammar.keyword(&cursor, ["auto", "none"]) { return keyword }
    return percentage(&cursor)
  }

  /// `<percentage [0,∞]>`: a negative percentage written out is invalid,
  /// and a math function's is clamped to 0 (CSS Values 4, section 10.12).
  private static func percentage(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if case .percentage(let number) = cursor.next?.tokenKind, number.value < 0 { return nil }
    return cursor.consumePercentage().map { .length(.percent(max($0, 0))) }
  }
}
