import StyleOutput

/// The `font-variant-*` longhands of CSS Fonts 4.
///
/// Three are single keywords. The other three are `normal` or a set of keywords that may be
/// written in any order, each at most once; their value is kept as the keywords in the order
/// the grammar lists them, which is how they serialize.
enum FontVariantProperties {
  static let caps = PropertyDefinition.keyword(
    .fontVariantCaps, ValueGrammar.keywords(of: FontVariantCaps.self))

  static let eastAsian = PropertyDefinition.longhand(.fontVariantEastAsian) { cursor in
    keywordSet(&cursor) { FontVariantEastAsian(keywords: $0)?.keywords }
  }

  static let emoji = PropertyDefinition.keyword(
    .fontVariantEmoji, ValueGrammar.keywords(of: FontVariantEmoji.self))

  static let ligatures = PropertyDefinition.longhand(.fontVariantLigatures) { cursor in
    if cursor.consumeKeyword("none") { return .keyword("none") }
    return keywordSet(&cursor) { FontVariantLigatures(keywords: $0)?.keywords }
  }

  static let numeric = PropertyDefinition.longhand(.fontVariantNumeric) { cursor in
    keywordSet(&cursor) { FontVariantNumeric(keywords: $0)?.keywords }
  }

  static let position = PropertyDefinition.keyword(
    .fontVariantPosition, ValueGrammar.keywords(of: FontVariantPosition.self))

  /// `initial`, or the keywords up to the end of the value when `ordered` accepts them,
  /// in the order it gives.
  static func keywordSet(
    _ cursor: inout ValueCursor, initial: String = "normal", ordered: ([String]) -> [String]?
  ) -> SpecifiedValue? {
    if cursor.consumeKeyword(initial) { return .keyword(initial) }
    var keywords: [String] = []
    while let keyword = cursor.nextKeyword {
      keywords.append(keyword)
      _ = cursor.consume()
    }
    guard !keywords.isEmpty, let canonical = ordered(keywords) else { return nil }
    return .keywords(canonical)
  }
}
