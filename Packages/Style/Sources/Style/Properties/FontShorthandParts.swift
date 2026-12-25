import CSSParser

/// The parts of a `font` value that is not a system font name: CSS Fonts 4, section 2.7,
/// `[ <'font-style'> || <font-variant-css2> || <'font-weight'> || <font-width-css3> ]?
/// <'font-size'> [ / <'line-height'> ]? <'font-family'>#`.
///
/// Each part keeps the component values it was written as, so that its specified value can be
/// serialized as written (`FontSpecifiedSerialization`); a part left out is nil.
struct FontShorthandParts {
  /// One part: its specified value and the component values it was written as.
  struct Part {
    var value: SpecifiedValue
    var components: ArraySlice<CSSComponentValue>
  }

  var style: Part?
  var variant: Part?
  var weight: Part?
  var width: Part?
  var size: Part
  var lineHeight: Part?
  var family: Part

  /// The specified values of `style`, `variant`, `weight`, `width`, `size`, `lineHeight`, and
  /// `family`, in that order, nil for the ones left out.
  var values: [SpecifiedValue?] {
    [style, variant, weight, width, size, lineHeight, family].map { $0?.value }
  }

  /// The parts of the rest of `cursor`'s value, which must all be consumed; nil when it does not
  /// match the grammar.
  static func parse(_ cursor: inout ValueCursor) -> Self? {
    var style: Part?
    var weight: Part?
    var width: Part?
    var variant: Part?
    // Up to four optional parts before the size. `normal` fits any of
    // them, so it only counts against the limit.
    var partCount = 0
    while partCount < 4 {
      partCount += 1
      if cursor.consumeKeyword("normal") {
        continue
      } else if style == nil, let part = part(&cursor, FontProperties.style) {
        style = part
      } else if variant == nil, let part = part(&cursor, smallCaps) {
        variant = part
      } else if weight == nil, let part = part(&cursor, FontProperties.weight) {
        weight = part
      } else if width == nil, let part = part(&cursor, cssLevel3Width) {
        width = part
      } else {
        break
      }
    }
    guard let size = part(&cursor, FontProperties.size) else { return nil }
    var lineHeight: Part?
    if cursor.consumeDelimiter("/") {
      guard let part = part(&cursor, FontProperties.lineHeightValue) else { return nil }
      lineHeight = part
    }
    let family = part(&cursor) { FontProperties.familyList(&$0).map(SpecifiedValue.fontFamily) }
    guard let family, cursor.isAtEnd else { return nil }
    return Self(
      style: style, variant: variant, weight: weight, width: width, size: size,
      lineHeight: lineHeight, family: family)
  }

  private static func part(
    _ cursor: inout ValueCursor, _ parse: (inout ValueCursor) -> SpecifiedValue?
  ) -> Part? {
    let start = cursor.position
    guard let value = cursor.attempt(parse) else { return nil }
    return Part(value: value, components: cursor.consumed(since: start))
  }

  /// `<font-variant-css2>`: `small-caps`, since `normal` is taken before.
  private static func smallCaps(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeKeyword("small-caps") ? .keyword("small-caps") : nil
  }

  /// `<font-width-css3>`: the keywords of `font-width`, not percentages.
  private static func cssLevel3Width(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard let keyword = cursor.nextKeyword, let percent = FontProperties.widthKeywords[keyword]
    else { return nil }
    _ = cursor.consume()
    return .number(percent)
  }
}
