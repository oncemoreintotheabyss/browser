extension Collator {
  /// [[AvailableLocales]]: the locales Foundation collates for.
  public static var availableLocales: AvailableLocales { .system }

  /// [[SortLocaleData]] and [[SearchLocaleData]] for a relevant extension
  /// key, default first: the collation types (a null default, then the
  /// root's), the case orders (`upper` first for Danish and Maltese, as
  /// CLDR's tailorings have it), and numeric collation off or on.
  ///
  /// ECMA-402 section 10.2.3: <https://tc39.es/ecma402/#sec-intl-collator-internal-slots>
  public static func localeData(locale: String, key: String) -> [String?] {
    switch key {
    case "co":
      let collations = LanguageTag(parsing: locale).map(LocaleInfo.collations(of:)) ?? []
      return [nil] + collations
    case "kf":
      return upperFirstLanguages.contains(language(of: locale))
        ? ["upper", "false", "lower"] : ["false", "lower", "upper"]
    case "kn":
      return ["false", "true"]
    default:
      return [nil]
    }
  }

  /// Whether a locale's collation ignores punctuation unless told
  /// otherwise: Thai's, whose CLDR tailoring sets `alternate=shifted`.
  public static func ignoresPunctuationByDefault(locale: String) -> Bool {
    language(of: locale) == "th"
  }

  static let upperFirstLanguages: Set<String> = ["da", "mt"]

  static func language(of locale: String) -> String {
    String(locale.prefix { $0 != "-" })
  }
}
