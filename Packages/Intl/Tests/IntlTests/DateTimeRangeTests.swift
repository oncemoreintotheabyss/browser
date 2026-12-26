import Intl
import Testing

@Suite struct DateTimeRangeTests {
  static let day = 86_400_000.0
  /// 2019-01-03T00:00:00Z.
  static let january3 = 1_546_473_600_000.0
  static let separator = "\u{2009}–\u{2009}"

  static func format(
    _ components: DateTimeComponents = DateTimeComponents(
      year: "numeric", month: "numeric", day: "numeric"),
    dateStyle: DateTimeStyle? = nil, timeStyle: DateTimeStyle? = nil
  ) -> DateTimeFormat {
    DateTimeFormat(
      DateTimeFormatOptions(
        locale: "en-US", calendar: "gregory", numberingSystem: "latn", timeZone: "UTC",
        hourCycle: nil, components: components, dateStyle: dateStyle, timeStyle: timeStyle))
  }

  static func text(_ format: DateTimeFormat, _ start: Double, _ end: Double) -> String {
    format.rangeParts(fromEpochMilliseconds: start, to: end).map(\.value).joined()
  }

  @Test func theSameDateIsWrittenOnce() {
    let format = Self.format()
    #expect(Self.text(format, Self.january3, Self.january3) == "1/3/2019")
    #expect(Self.text(format, Self.january3, Self.january3 + 3_600_000) == "1/3/2019")
    let parts = format.rangeParts(fromEpochMilliseconds: Self.january3, to: Self.january3)
    #expect(parts.allSatisfy { $0.source == .shared })
  }

  @Test func theLargestDifferenceChoosesThePattern() {
    let format = Self.format()
    #expect(
      Self.text(format, Self.january3, Self.january3 + 2 * Self.day)
        == "1/3/2019\(Self.separator)1/5/2019")
    let short = Self.format(DateTimeComponents(year: "numeric", month: "short", day: "numeric"))
    #expect(
      Self.text(short, Self.january3, Self.january3 + 2 * Self.day)
        == "Jan 3\(Self.separator)5, 2019")
    #expect(
      Self.text(short, Self.january3, Self.january3 + 60 * Self.day)
        == "Jan 3\(Self.separator)Mar 4, 2019")
    #expect(
      Self.text(short, Self.january3, Self.january3 + 426 * Self.day)
        == "Jan 3, 2019\(Self.separator)Mar 4, 2020")
  }

  @Test func eachPieceSaysWhichDateItWrites() {
    let short = Self.format(DateTimeComponents(year: "numeric", month: "short", day: "numeric"))
    let parts = short.rangeParts(
      fromEpochMilliseconds: Self.january3, to: Self.january3 + 2 * Self.day)
    #expect(
      parts == [
        DateTimeRangePart(type: .month, value: "Jan", source: .shared),
        DateTimeRangePart(type: .literal, value: " ", source: .shared),
        DateTimeRangePart(type: .day, value: "3", source: .startRange),
        DateTimeRangePart(type: .literal, value: Self.separator, source: .shared),
        DateTimeRangePart(type: .day, value: "5", source: .endRange),
        DateTimeRangePart(type: .literal, value: ", ", source: .shared),
        DateTimeRangePart(type: .year, value: "2019", source: .shared),
      ])
  }

  @Test func aStyleWidensItsFields() {
    let format = Self.format(dateStyle: .short)
    #expect(
      Self.text(format, Self.january3, Self.january3 + 366 * Self.day)
        == "1/3/19\(Self.separator)1/4/20")
  }

  @Test func timesDifferingOnlyInTheTimeShareTheDate() {
    let format = Self.format(
      DateTimeComponents(
        year: "numeric", month: "numeric", day: "numeric", hour: "numeric",
        minute: "numeric"))
    let ten = Self.january3 + 10 * 3_600_000
    #expect(
      Self.text(format, ten, ten + 3_600_000) == "1/3/2019, 10:00\(Self.separator)11:00\u{202F}AM")
    #expect(
      Self.text(format, ten, ten + Self.day)
        == "1/3/2019, 10:00\u{202F}AM\(Self.separator)1/4/2019, 10:00\u{202F}AM")
  }

  @Test func timesWithSecondsShareTheDateAroundTheFallback() {
    let format = Self.format(
      DateTimeComponents(
        year: "numeric", month: "numeric", day: "numeric", hour: "numeric",
        minute: "numeric", second: "numeric"))
    let ten = Self.january3 + 10 * 3_600_000
    #expect(
      Self.text(format, ten, ten + 3_600_000)
        == "1/3/2019, 10:00:00\u{202F}AM\(Self.separator)11:00:00\u{202F}AM")
  }

  @Test func fieldsSmallerThanThePatternShowsAreNotCompared() {
    let format = Self.format(DateTimeComponents(minute: "numeric", second: "numeric"))
    #expect(Self.text(format, Self.january3 + 123_234, Self.january3 + 123_567) == "02:03")
  }

  @Test func aDayPeriodDifferenceTakesTheHoursPattern() {
    let format = DateTimeFormat(
      DateTimeFormatOptions(
        locale: "en-US", calendar: "gregory", numberingSystem: "latn", timeZone: "UTC",
        hourCycle: "h23", components: DateTimeComponents(hour: "numeric", minute: "numeric")))
    let ten = Self.january3 + 10 * 3_600_000
    #expect(Self.text(format, ten, ten + 3 * 3_600_000) == "10:00\(Self.separator)13:00")
  }

  @Test func withoutAnIntervalFormatTheFallbackJoinsTwoDates() {
    let format = Self.format(DateTimeComponents(minute: "numeric", second: "numeric"))
    #expect(
      Self.text(format, Self.january3 + 123_000, Self.january3 + 133_000)
        == "02:03\(Self.separator)02:13")
  }
}
