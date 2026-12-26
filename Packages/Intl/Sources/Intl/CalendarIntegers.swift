/// A calendar's arithmetic year, ordinal month, and day, not necessarily a
/// date of the calendar.
public struct CalendarIntegers: Equatable, Sendable {
  public var year: Int
  public var month: Int
  public var day: Int

  public init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }
}

/// How an operation treats a month or day a date does not have: clamped
/// to the nearest one it has, or an error.
public enum CalendarOverflow: Sendable {
  case constrain
  case reject
}

/// A Date Duration Record: years, months, weeks, and days.
public struct CalendarDuration: Equatable, Sendable {
  public var years: Int
  public var months: Int
  public var weeks: Int
  public var days: Int

  public init(years: Int = 0, months: Int = 0, weeks: Int = 0, days: Int = 0) {
    self.years = years
    self.months = months
    self.weeks = weeks
    self.days = days
  }
}

/// The largest unit a difference between dates is given in.
public enum CalendarDurationUnit: Sendable {
  case year
  case month
  case week
  case day
}
