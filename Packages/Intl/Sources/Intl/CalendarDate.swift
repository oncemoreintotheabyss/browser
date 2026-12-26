/// A Calendar Date Record: what a calendar other than the ISO 8601 one says
/// of a day. The week of the year is left out: no such calendar defines one.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-calendar-date-records>
public struct CalendarDate: Equatable, Sendable {
  /// The era, nil for a calendar without eras.
  public var era: String?
  /// The year in its era, nil for a calendar without eras.
  public var eraYear: Int?
  /// The arithmetic year, counted from the calendar's epoch year.
  public var year: Int
  /// The month's position in its year, from 1.
  public var month: Int
  public var monthCode: MonthCode
  public var day: Int
  /// The day's position in its year, from 1.
  public var dayOfYear: Int
  public var daysInMonth: Int
  public var daysInYear: Int
  public var monthsInYear: Int
  /// Whether the year has more days, or more months, than a common one.
  public var inLeapYear: Bool
}
