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
    return parse(&cursor)
  }

  private static func parse(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var style: SpecifiedValue?
    var weight: SpecifiedValue?
    var width: SpecifiedValue?
    var variant: SpecifiedValue?
    // Up to four optional parts before the size. `normal` fits any of
    // them, so it only counts against the limit.
    var partCount = 0
    while partCount < 4 {
      partCount += 1
      if cursor.consumeKeyword("normal") {
        continue
      } else if style == nil, let value = cursor.attempt(FontProperties.style) {
        style = value
      } else if variant == nil, cursor.consumeKeyword("small-caps") {
        variant = .keyword("small-caps")
      } else if weight == nil, let value = cursor.attempt(FontProperties.weight) {
        weight = value
      } else if width == nil, let value = cursor.attempt(cssLevel3Width) {
        width = value
      } else {
        break
      }
    }
    guard let size = cursor.attempt(FontProperties.size) else { return nil }
    var lineHeight: SpecifiedValue?
    if cursor.consumeDelimiter("/") {
      guard let value = cursor.attempt(FontProperties.lineHeightValue) else { return nil }
      lineHeight = value
    }
    guard let families = FontProperties.familyList(&cursor), cursor.isAtEnd else { return nil }
    let values = [style, variant, weight, width, size, lineHeight, .fontFamily(families)].map {
      $0.map(DeclaredValue.specified) ?? .cssWide(.initial)
    }
    return values + resetOnly
  }

  /// `<font-width-css3>`: the keywords of `font-width`, not percentages.
  private static func cssLevel3Width(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard let keyword = cursor.nextKeyword, let percent = FontProperties.widthKeywords[keyword]
    else { return nil }
    _ = cursor.consume()
    return .number(percent)
  }
}
