import StyleOutput

/// The `font` shorthand: CSS Fonts 4, section 2.7.
///
/// `[ <'font-style'> || <font-variant-css2> || <'font-weight'> ||
/// <font-width-css3> ]? <'font-size'> [ / <'line-height'> ]?
/// <'font-family'># | <system-font-family-name>`.
///
/// Every longhand it sets is first reset to its initial value, then given
/// what the value names, `small-caps` setting `font-variant-caps`. A system
/// font name sets the `system-ui` family and initial values for the rest:
/// there are no platform font preferences to read yet.
enum FontShorthand {
  static let longhands: [StyleProperty] = [
    .fontStyle, .fontVariantCaps, .fontWeight, .fontStretch, .fontSize, .lineHeight,
    .fontFamily, .fontVariantEastAsian, .fontVariantEmoji, .fontVariantLigatures,
    .fontVariantNumeric, .fontVariantPosition,
  ]

  /// The variant longhands other than `font-variant-caps`, which the shorthand only resets.
  private static let resetOnly = Array(repeating: DeclaredValue.cssWide(.initial), count: 5)

  static let systemFonts: Set<String> = [
    "caption", "icon", "menu", "message-box", "small-caption", "status-bar",
  ]

  static let definition = PropertyDefinition(
    longhands: longhands.map(PropertyID.physical), parse: parseShorthand)

  private static func parseShorthand(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    if let keyword = cursor.nextKeyword, systemFonts.contains(keyword) {
      _ = cursor.consume()
      guard cursor.isAtEnd else { return nil }
      return Array(repeating: .cssWide(.initial), count: 6)
        + [.specified(.fontFamily([.generic(.systemUI)]))] + resetOnly
    }
    guard let parts = FontShorthandParts.parse(&cursor) else { return nil }
    let values = parts.values.map { $0.map(DeclaredValue.specified) ?? .cssWide(.initial) }
    return values + resetOnly
  }
}
