import StyleOutput

/// The `font-variant` shorthand: CSS Fonts 4, section 6.11.
///
/// `normal | none | [ <ligatures> || <caps> || <alternates> || <numeric> || <east-asian> ||
/// [ sub | super ] || [ text | emoji | unicode ] ]`, each part the grammar of its longhand.
/// `normal` resets every longhand, `none` sets `font-variant-ligatures: none` and resets the
/// rest. The alternates are not parsed, since `StyleOutput` has no `font-variant-alternates`:
/// a value that names them is invalid.
enum FontVariantShorthand {
  /// The longhands in the order the grammar lists them, which is how the shorthand serializes.
  static let longhands: [StyleProperty] = [
    .fontVariantLigatures, .fontVariantCaps, .fontVariantNumeric, .fontVariantEastAsian,
    .fontVariantPosition, .fontVariantEmoji,
  ]

  static let definition = PropertyDefinition(
    longhands: longhands.map(PropertyID.physical), parse: parse)

  private static let normal = SpecifiedValue.keyword("normal")

  private static func parse(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var keywords: [String] = []
    while let keyword = cursor.nextKeyword {
      keywords.append(keyword)
      _ = cursor.consume()
    }
    guard cursor.isAtEnd, !keywords.isEmpty else { return nil }
    let values: [SpecifiedValue]? =
      switch keywords {
      case ["normal"]: Array(repeating: normal, count: longhands.count)
      case ["none"]: [.keyword("none")] + Array(repeating: normal, count: longhands.count - 1)
      default: values(of: keywords)
      }
    return values?.map(DeclaredValue.specified)
  }

  /// Each longhand's value, in the order of `longhands`, or nil when a keyword belongs to no
  /// longhand or two keywords clash.
  private static func values(of keywords: [String]) -> [SpecifiedValue]? {
    var parts = Parts()
    for keyword in keywords {
      guard parts.add(keyword) else { return nil }
    }
    guard let ligatures = FontVariantLigatures(keywords: parts.ligatures),
      let numeric = FontVariantNumeric(keywords: parts.numeric),
      let eastAsian = FontVariantEastAsian(keywords: parts.eastAsian)
    else { return nil }
    return [
      keywordSet(ligatures.keywords), parts.caps.map(SpecifiedValue.keyword) ?? normal,
      keywordSet(numeric.keywords), keywordSet(eastAsian.keywords),
      parts.position.map(SpecifiedValue.keyword) ?? normal,
      parts.emoji.map(SpecifiedValue.keyword) ?? normal,
    ]
  }

  private static func keywordSet(_ keywords: [String]) -> SpecifiedValue {
    keywords.isEmpty ? normal : .keywords(keywords)
  }

  /// The keywords sorted by the longhand they belong to.
  private struct Parts {
    static let caps = ValueGrammar.keywords(of: FontVariantCaps.self).subtracting(["normal"])
    static let position = ValueGrammar.keywords(of: FontVariantPosition.self)
      .subtracting(["normal"])
    static let emoji = ValueGrammar.keywords(of: FontVariantEmoji.self).subtracting(["normal"])

    var ligatures: [String] = []
    var caps: String?
    var numeric: [String] = []
    var eastAsian: [String] = []
    var position: String?
    var emoji: String?

    /// Files `keyword` under its longhand; false when it belongs to none or fills a single
    /// keyword's place twice. Clashes within a set are found when the set is read.
    mutating func add(_ keyword: String) -> Bool {
      if Self.caps.contains(keyword) {
        guard caps == nil else { return false }
        caps = keyword
      } else if Self.position.contains(keyword) {
        guard position == nil else { return false }
        position = keyword
      } else if Self.emoji.contains(keyword) {
        guard emoji == nil else { return false }
        emoji = keyword
      } else if keyword != "none", FontVariantLigatures(keywords: [keyword]) != nil {
        ligatures.append(keyword)
      } else if FontVariantNumeric(keywords: [keyword]) != nil {
        numeric.append(keyword)
      } else if FontVariantEastAsian(keywords: [keyword]) != nil {
        eastAsian.append(keyword)
      } else {
        return false
      }
      return true
    }
  }
}
