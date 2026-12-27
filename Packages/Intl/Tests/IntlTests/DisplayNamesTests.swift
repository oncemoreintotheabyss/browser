import Intl
import Testing

@Suite struct DisplayNamesTests {
  func names(_ type: DisplayNamesType, locale: String = "en", style: DisplayNamesStyle = .long)
    -> DisplayNames
  {
    DisplayNames(locale: locale, style: style, type: type, languageDisplay: .standard)
  }

  @Test func aRegionIsNamedInTheLocale() {
    #expect(names(.region).name(of: "US") == "United States")
    #expect(names(.region, locale: "fr").name(of: "US") == "États-Unis")
  }

  @Test func anUnknownCodeHasNoName() {
    #expect(names(.region).name(of: "AA") == nil)
    #expect(names(.currency).name(of: "ABC") == nil)
  }

  @Test func aLanguageNameIncludesItsRegion() {
    #expect(names(.language).name(of: "en-US") == "English (United States)")
  }

  @Test func scriptsCalendarsAndCurrenciesAreNamed() {
    #expect(names(.script).name(of: "Latn") == "Latin")
    #expect(names(.calendar).name(of: "gregory") == "Gregorian Calendar")
    #expect(names(.currency).name(of: "USD") == "US Dollar")
    #expect(names(.currency, style: .short).name(of: "USD") == "$")
  }

  @Test(arguments: SupportedValues.calendars)
  func everySupportedCalendarIsNamed(calendar: String) {
    #expect(names(.calendar).name(of: calendar) != nil)
  }

  @Test(arguments: [
    (DisplayNamesType.language, "EN-latn-us", "en-Latn-US"),
    (.language, "iw", "he"),
    (.region, "us", "US"),
    (.region, "419", "419"),
    (.script, "LATN", "Latn"),
    (.currency, "usd", "USD"),
    (.calendar, "Gregory", "gregory"),
    (.dateTimeField, "weekOfYear", "weekOfYear"),
  ])
  func codesAreCanonicalized(type: DisplayNamesType, code: String, canonical: String) {
    #expect(DisplayNames.canonicalCode(code, type: type) == canonical)
  }

  @Test(arguments: [
    (DisplayNamesType.language, "en-u-ca-gregory"),
    (.language, "root"),
    (.language, "en_GB"),
    (.region, "USA"),
    (.script, "Lat"),
    (.currency, "US"),
    (.calendar, "gregory_x"),
    (.dateTimeField, "week"),
  ])
  func invalidCodesHaveNoCanonicalForm(type: DisplayNamesType, code: String) {
    #expect(DisplayNames.canonicalCode(code, type: type) == nil)
  }
}
