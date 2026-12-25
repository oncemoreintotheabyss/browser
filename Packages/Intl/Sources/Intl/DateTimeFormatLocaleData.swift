extension DateTimeFormat {
  /// [[AvailableLocales]]: the locales Foundation formats dates for.
  public static var availableLocales: AvailableLocales { .system }

  /// [[LocaleData]] for the `ca` and `hc` relevant extension keys, default
  /// first: the region's preferred calendars, then every other calendar
  /// Intl supports; and the hour cycles after a null default.
  ///
  /// ECMA-402 section 11.2.3: <https://tc39.es/ecma402/#sec-intl.datetimeformat-internal-slots>
  public static func localeData(locale: String, key: String) -> [String?] {
    switch key {
    case "ca":
      let preferred = LanguageTag(parsing: locale).map(LocaleInfo.calendars(of:)) ?? []
      let rest = SupportedValues.calendars.filter { !preferred.contains($0) }
      return preferred + rest
    case "hc":
      return [nil, "h11", "h12", "h23", "h24"]
    default:
      return [nil]
    }
  }

  /// The locale's own hour cycle, the first of its preferred ones.
  public static func defaultHourCycle(locale: String) -> String {
    LanguageTag(parsing: locale).flatMap { LocaleInfo.hourCycles(of: $0).first } ?? "h23"
  }
}
