import Intl
import Testing

@Suite struct DateTimeFormatTests {
  /// 2024-03-05T14:07:09.123Z.
  static let time = 1_709_647_629_123.0

  static func format(
    _ components: DateTimeComponents, locale: String = "en-US", calendar: String = "gregory",
    numberingSystem: String = "latn", timeZone: String = "UTC", hourCycle: String? = nil
  ) -> DateTimeFormat {
    DateTimeFormat(
      DateTimeFormatOptions(
        locale: locale, calendar: calendar, numberingSystem: numberingSystem,
        timeZone: timeZone, hourCycle: hourCycle, components: components))
  }

  static func text(_ format: DateTimeFormat, _ time: Double = time) -> String {
    format.parts(ofEpochMilliseconds: time).map(\.value).joined()
  }

  @Test func numericDateInEnglish() {
    let format = Self.format(DateTimeComponents(year: "numeric", month: "numeric", day: "numeric"))
    #expect(Self.text(format) == "3/5/2024")
    #expect(
      format.resolvedComponents
        == DateTimeComponents(year: "numeric", month: "numeric", day: "numeric"))
  }

  @Test func longDateAndTimeWithParts() {
    let components = DateTimeComponents(
      weekday: "long", year: "numeric", month: "long", day: "numeric", hour: "numeric",
      minute: "2-digit")
    let parts = Self.format(components).parts(ofEpochMilliseconds: Self.time)
    #expect(parts.map(\.value).joined() == "Tuesday, March 5, 2024 at 2:07\u{202F}PM")
    #expect(
      parts.map(\.type) == [
        .weekday, .literal, .month, .literal, .day, .literal, .year, .literal, .hour, .literal,
        .minute, .literal, .dayPeriod,
      ])
  }

  @Test func theHourCycleChangesTheHourLetter() {
    let components = DateTimeComponents(hour: "numeric", minute: "numeric")
    let h23 = Self.format(components, hourCycle: "h23")
    #expect(Self.text(h23) == "14:07")
    #expect(h23.resolvedHourCycle == "h23")
    #expect(Self.format(components).resolvedHourCycle == "h12")
    #expect(Self.format(components, locale: "en-GB").resolvedHourCycle == "h23")
  }

  @Test func theTimeZoneMovesTheTime() {
    let components = DateTimeComponents(hour: "numeric", minute: "numeric", timeZoneName: "short")
    #expect(
      Self.text(Self.format(components, timeZone: "America/New_York")) == "9:07\u{202F}AM EST")
    #expect(Self.text(Self.format(components, timeZone: "+05:30")) == "7:37\u{202F}PM GMT+5:30")
  }

  @Test func germanAndJapaneseDates() {
    let components = DateTimeComponents(year: "numeric", month: "short", day: "numeric")
    #expect(Self.text(Self.format(components, locale: "de-DE")) == "5. März 2024")
    #expect(Self.text(Self.format(components, locale: "ja-JP")) == "2024年3月5日")
  }

  @Test func aNumberingSystemWritesTheDigits() {
    let components = DateTimeComponents(day: "numeric")
    #expect(Self.text(Self.format(components, numberingSystem: "arab")) == "٥")
  }

  @Test func theGregorianCalendarIsProleptic() {
    let components = DateTimeComponents(year: "numeric", month: "numeric", day: "numeric")
    // 1000-01-01T00:00:00Z in the proleptic Gregorian calendar.
    #expect(Self.text(Self.format(components), -30_610_224_000_000) == "1/1/1000")
  }

  @Test func fractionalSecondDigits() {
    let components = DateTimeComponents(second: "numeric", fractionalSecondDigits: 2)
    let format = Self.format(components)
    #expect(Self.text(format) == "9.12")
    #expect(format.resolvedComponents.fractionalSecondDigits == 2)
  }

  @Test func localeData() {
    #expect(DateTimeFormat.localeData(locale: "en-US", key: "ca").first == "gregory")
    #expect(DateTimeFormat.localeData(locale: "th-TH", key: "ca").first == "buddhist")
    #expect(DateTimeFormat.localeData(locale: "en-US", key: "ca").contains("japanese"))
    #expect(
      DateTimeFormat.localeData(locale: "en-US", key: "hc") == [nil, "h11", "h12", "h23", "h24"])
    #expect(DateTimeFormat.defaultHourCycle(locale: "en-US") == "h12")
    #expect(DateTimeFormat.defaultHourCycle(locale: "de-DE") == "h23")
  }

  @Test(arguments: [
    ("en-US", "h12", "h23"),
    ("de-DE", "h12", "h23"),
    ("ja", "h11", "h23"),
  ])
  func theTwelveAndTwentyFourHourCycles(locale: String, twelve: String, twentyFour: String) {
    #expect(DateTimeFormat.hourCycle12(locale: locale) == twelve)
    #expect(DateTimeFormat.hourCycle24(locale: locale) == twentyFour)
  }

  @Test func styles() {
    let format = DateTimeFormat(
      DateTimeFormatOptions(
        locale: "en-US", calendar: "gregory", numberingSystem: "latn", timeZone: "UTC",
        hourCycle: nil, components: DateTimeComponents(), dateStyle: .medium, timeStyle: .short))
    #expect(Self.text(format) == "Mar 5, 2024 at 2:07\u{202F}PM")
  }
}
