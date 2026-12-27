/// What ResolveLocale chose: the locale with the Unicode extension keywords
/// that were requested and supported, the locale whose data to use, and a
/// value for each relevant extension key (none where the locale data's
/// default is null).
public struct ResolvedLocale: Hashable, Sendable {
  public var locale: String
  public var dataLocale: String
  public var values: [String: String]
}

extension AvailableLocales {
  /// ResolveLocale ( availableLocales, requestedLocales, options,
  /// relevantExtensionKeys, localeData ), with LookupMatcher as the matcher
  /// for both `lookup` and `best fit`.
  ///
  /// `options` holds the value of each key an option gave: a string, or nil
  /// for null, as Intl.DateTimeFormat's `hour12` gives [[hc]].
  /// `localeData(locale, key)` lists the values a locale supports for a
  /// key, its default first; an empty list is a default of null, and so is
  /// a nil, which [[co]]'s lists begin with.
  ///
  /// ECMA-402 section 9.2.7: <https://tc39.es/ecma402/#sec-resolvelocale>
  public func resolveLocale(
    _ requestedLocales: [String],
    options: [String: String?],
    relevantExtensionKeys: [String],
    localeData: (_ locale: String, _ key: String) -> [String?]
  ) -> ResolvedLocale {
    let match = lookupMatcher(requestedLocales)
    let keywords = match.unicodeExtension?.keywords ?? []
    var supportedKeywords: [UnicodeKeyword] = []
    var values: [String: String] = [:]
    for key in relevantExtensionKeys {
      let keyLocaleData = localeData(match.locale, key)
      var value = keyLocaleData.first ?? nil
      var supportedKeyword: UnicodeKeyword?
      if let entry = keywords.first(where: { $0.key == key }) {
        let requestedValue = entry.value.joined(separator: "-")
        if !entry.value.isEmpty, keyLocaleData.contains(requestedValue) {
          value = requestedValue
          supportedKeyword = entry
        } else if entry.value.isEmpty, keyLocaleData.contains("true") {
          value = "true"
          supportedKeyword = UnicodeKeyword(key: key)
        }
      }
      if let option = options[key] {
        let optionValue = option.map { Self.canonicalizedValue(key: key, value: $0) }
        if optionValue != value, keyLocaleData.contains(optionValue) {
          value = optionValue
          supportedKeyword = nil
        }
      }
      if let supportedKeyword { supportedKeywords.append(supportedKeyword) }
      values[key] = value
    }
    return ResolvedLocale(
      locale: Self.insertingUnicodeExtension(supportedKeywords, into: match.locale),
      dataLocale: match.locale, values: values)
  }

  /// CanonicalizeUValue ( key, value ) of an option's value in lowercase,
  /// with `true` for the empty string.
  ///
  /// ECMA-402 section 6.2.1.1: <https://tc39.es/ecma402/#sec-canonicalizeuvalue>
  static func canonicalizedValue(key: String, value: String) -> String {
    let subtags = value.lowercased().split(separator: "-").map(String.init)
    let keyword = UnicodeKeyword(key: key, value: subtags)
    let canonical = UnicodeExtension(keywords: [keyword]).replacingAliases(.standard)
    let joined = canonical.keywords[0].value.joined(separator: "-")
    return joined.isEmpty ? "true" : joined
  }

  /// InsertUnicodeExtensionAndCanonicalize ( locale, « », keywords ), for
  /// a locale without one; the locale itself when there are no keywords.
  ///
  /// ECMA-402 section 6.2.4: <https://tc39.es/ecma402/#sec-insert-unicode-extension-and-canonicalize>
  static func insertingUnicodeExtension(_ keywords: [UnicodeKeyword], into locale: String)
    -> String
  {
    guard !keywords.isEmpty, var tag = LanguageTag(parsing: locale) else { return locale }
    tag.unicodeExtension = UnicodeExtension(keywords: keywords)
    return tag.canonicalized.description
  }
}
