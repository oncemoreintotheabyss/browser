/// The date and time components Intl.DateTimeFormat shows, each the
/// string its option takes (`numeric`, `2-digit`, `narrow`, `short`,
/// `long`, or a time zone name's style), nil where it is not shown: the
/// options of ECMA-402's Table 16 and, resolved, what a pattern shows.
public struct DateTimeComponents: Hashable, Sendable {
  public var weekday: String?
  public var era: String?
  public var year: String?
  public var month: String?
  public var day: String?
  public var dayPeriod: String?
  public var hour: String?
  public var minute: String?
  public var second: String?
  public var fractionalSecondDigits: Int?
  public var timeZoneName: String?

  public init(
    weekday: String? = nil, era: String? = nil, year: String? = nil, month: String? = nil,
    day: String? = nil, dayPeriod: String? = nil, hour: String? = nil, minute: String? = nil,
    second: String? = nil, fractionalSecondDigits: Int? = nil, timeZoneName: String? = nil
  ) {
    self.weekday = weekday
    self.era = era
    self.year = year
    self.month = month
    self.day = day
    self.dayPeriod = dayPeriod
    self.hour = hour
    self.minute = minute
    self.second = second
    self.fractionalSecondDigits = fractionalSecondDigits
    self.timeZoneName = timeZoneName
  }

  /// Whether a date component is shown: the weekday, year, month, or day.
  public var hasDateComponent: Bool {
    weekday != nil || year != nil || month != nil || day != nil
  }

  /// Whether a time component is shown: the day period, hour, minute,
  /// second, or fractional second digits.
  public var hasTimeComponent: Bool {
    dayPeriod != nil || hour != nil || minute != nil || second != nil
      || fractionalSecondDigits != nil
  }

  /// Whether any component is shown.
  public var isEmpty: Bool {
    !hasDateComponent && !hasTimeComponent && era == nil && timeZoneName == nil
  }
}
