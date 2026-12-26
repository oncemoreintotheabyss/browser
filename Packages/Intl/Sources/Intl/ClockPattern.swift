/// How a locale writes hours, minutes, and seconds as a clock, for
/// Intl.DurationFormat's numeric units: ECMA-402's [[DigitalFormat]] locale
/// data, from CLDR's duration unit patterns `hm` and `ms`, such as `h:mm`
/// and `m:ss`.
public struct ClockPattern: Hashable, Sendable {
  /// What goes between hours and minutes: [[HourMinuteSeparator]].
  public let hourMinuteSeparator: String
  /// What goes between minutes and seconds: [[MinuteSecondSeparator]].
  public let minuteSecondSeparator: String
  /// Whether hours are written with two digits: [[TwoDigitHours]].
  public let twoDigitHours: Bool

  /// A locale's clock, a language tag without extensions, falling back as
  /// `LocaleFallback` does to CLDR root's.
  public static func of(locale: String) -> ClockPattern {
    let patterns = ClockPatternData.standard.patterns
    let found = LocaleFallback.chain(locale).lazy.compactMap { patterns[$0] }.first
    return found ?? ClockPattern(hourMinute: "h:mm", minuteSecond: "m:ss")
  }

  init(hourMinute: String, minuteSecond: String) {
    hourMinuteSeparator = Self.separator(in: hourMinute)
    minuteSecondSeparator = Self.separator(in: minuteSecond)
    twoDigitHours = hourMinute.hasPrefix("hh")
  }

  /// The text between a pattern's two fields, such as `:` in `h:mm`.
  private static func separator(in pattern: String) -> String {
    let first = pattern.first
    let afterFirst = pattern.drop { $0 == first }
    let second = afterFirst.firstIndex { $0 == "m" || $0 == "s" } ?? afterFirst.endIndex
    return String(afterFirst[..<second])
  }
}

/// CLDR's clock patterns, `locale hm ms` lines from `duration-patterns.txt`,
/// read the first time they are used.
struct ClockPatternData: Sendable {
  static let standard = ClockPatternData()

  /// Each locale's clock.
  let patterns: [String: ClockPattern]

  private init() {
    var patterns: [String: ClockPattern] = [:]
    for record in LocaleDataResource.records(named: "duration-patterns") where record.count == 3 {
      patterns[record[0]] = ClockPattern(hourMinute: record[1], minuteSecond: record[2])
    }
    self.patterns = patterns
  }
}
