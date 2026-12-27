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
    hourCycles(locale: locale).first ?? "h23"
  }

  /// [[HourCycle12]]: the locale's preferred 12-hour cycle, `h11` or `h12`.
  public static func hourCycle12(locale: String) -> String {
    hourCycles(locale: locale).first { $0 == "h11" || $0 == "h12" } ?? "h12"
  }

  /// [[HourCycle24]]: the locale's preferred 24-hour cycle, `h23` or `h24`.
  public static func hourCycle24(locale: String) -> String {
    hourCycles(locale: locale).first { $0 == "h23" || $0 == "h24" } ?? "h23"
  }

  /// The hour cycles CLDR allows in the locale, most preferred first.
  private static func hourCycles(locale: String) -> [String] {
    LanguageTag(parsing: locale).map(LocaleInfo.hourCycles(of:)) ?? []
  }
}
