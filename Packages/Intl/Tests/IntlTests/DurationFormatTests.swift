import Intl
import Testing

@Suite struct DurationFormatTests {
  /// The options the constructor resolves, given each unit's option.
  static func options(
    _ style: DurationFormatStyle, given: [DurationUnit: DurationUnitStyle] = [:],
    displays: [DurationUnit: DurationUnitDisplay] = [:], fractionalDigits: Int? = nil
  ) -> DurationFormatOptions? {
    var units: [DurationUnit: DurationUnitOptions] = [:]
    var previous: DurationUnitStyle?
    for unit in DurationUnit.allCases {
      let (resolved, displayDefault) = unit.style(
        given: given[unit], baseStyle: style, previous: previous)
      guard
        let unitOptions = unit.options(
          style: resolved, display: displays[unit] ?? displayDefault, previous: previous,
          twoDigitHours: false)
      else { return nil }
      units[unit] = unitOptions
      if ![.years, .months, .weeks, .days, .nanoseconds].contains(unit) {
        previous = unitOptions.style
      }
    }
    return DurationFormatOptions(
      locale: "en", numberingSystem: "latn", style: style, units: units,
      fractionalDigits: fractionalDigits)
  }

  static func duration(_ values: [DurationUnit: String]) -> DurationFields {
    DurationFields(values.mapValues { DecimalValue(parsing: $0)! })
  }

  static func written(
    _ values: [DurationUnit: String], _ options: DurationFormatOptions?
  ) -> String {
    guard let options else { return "invalid options" }
    return DurationFormat(options).parts(of: duration(values)).map(\.value).joined()
  }

  @Test func theDigitalStyleWritesAClock() throws {
    let digital = try #require(Self.options(.digital))
    #expect(digital.units[.hours] == DurationUnitOptions(style: .numeric, display: .always))
    #expect(digital.units[.minutes] == DurationUnitOptions(style: .twoDigit, display: .always))
    #expect(digital.units[.milliseconds] == DurationUnitOptions(style: .fractional, display: .auto))
    #expect(digital.units[.days] == DurationUnitOptions(style: .short, display: .auto))
    #expect(Self.written([.hours: "1", .minutes: "2", .seconds: "3"], digital) == "1:02:03")
    #expect(
      Self.written([.days: "1", .seconds: "1", .milliseconds: "500"], digital)
        == "1 day, 0:00:01.5")
    #expect(Self.written([.hours: "1234", .minutes: "1234567"], digital) == "1234:1234567:00")
  }

  @Test func zeroHoursCanBeLeftOut() {
    let digital = Self.options(.digital, displays: [.hours: .auto])
    #expect(Self.written([.seconds: "2"], digital) == "00:02")
    #expect(Self.written([.days: "1", .minutes: "1", .seconds: "2"], digital) == "1 day, 01:02")
    #expect(
      Self.written([.days: "-1", .minutes: "-1", .seconds: "-2"], digital)
        == "-1 day, 01:02")
    #expect(Self.written([.minutes: "-1", .seconds: "-2"], digital) == "-01:02")
  }

  @Test func eachStyleWritesUnitsByName() {
    let values: [DurationUnit: String] = [.hours: "1", .minutes: "2", .seconds: "30"]
    #expect(Self.written(values, Self.options(.long)) == "1 hour, 2 minutes, 30 seconds")
    #expect(Self.written(values, Self.options(.short)) == "1 hr, 2 min, 30 sec")
    #expect(Self.written(values, Self.options(.narrow)) == "1h 2m 30s")
  }

  @Test func numericUnitsAfterNamedOnes() {
    let mixed = Self.options(.short, given: [.minutes: .numeric, .seconds: .numeric])
    #expect(
      Self.written([.days: "5", .hours: "1", .minutes: "2", .seconds: "3"], mixed)
        == "5 days, 1 hr, 2:03")
  }

  @Test func aFractionOfASecondIsExact() {
    let digital = Self.options(.digital)
    #expect(
      Self.written([.seconds: "10000000", .nanoseconds: "1"], digital)
        == "0:00:10000000.000000001")
    let fixed = Self.options(.digital, fractionalDigits: 2)
    #expect(Self.written([.seconds: "1", .milliseconds: "999"], fixed) == "0:00:01.99")
    let short = Self.options(.short, given: [.microseconds: .numeric])
    #expect(
      Self.written([.milliseconds: "1", .microseconds: "2", .nanoseconds: "3"], short)
        == "1.002003 ms")
  }

  @Test func onlyTheFirstUnitShowsTheSign() {
    let long = Self.options(.long)
    #expect(Self.written([.hours: "-1", .minutes: "-2"], long) == "-1 hour, 2 minutes")
    let always = Self.options(.long, displays: [.years: .always])
    #expect(Self.written([.hours: "-1"], always) == "-0 years, 1 hour")
    #expect(Self.written([.years: "-0"], always) == "0 years")
  }

  @Test func conflictingStylesAreInvalid() {
    #expect(Self.options(.long, given: [.hours: .numeric, .minutes: .long]) == nil)
    #expect(Self.options(.long, given: [.milliseconds: .numeric, .microseconds: .long]) == nil)
    #expect(
      Self.options(.long, given: [.seconds: .numeric], displays: [.milliseconds: .always])
        == nil)
  }

  @Test func theClockFollowsTheLocale() {
    #expect(ClockPattern.of(locale: "en").hourMinuteSeparator == ":")
    #expect(ClockPattern.of(locale: "da").minuteSecondSeparator == ".")
    #expect(ClockPattern.of(locale: "af").twoDigitHours)
  }
}
