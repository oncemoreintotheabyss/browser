import Intl

/// A Calendar Date Record: what a calendar says of an ISO date. The week
/// of the year is nil outside the ISO 8601 calendar, which alone defines
/// one.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendar-date-records>
struct CalendarDateRecord {
  var era: String?
  var eraYear: Int?
  var year: Int
  var month: Int
  var monthCode: String
  var day: Int
  var dayOfWeek: Int
  var dayOfYear: Int
  var weekOfYear: Int?
  var yearOfWeek: Int?
  var daysInMonth: Int
  var daysInYear: Int
  var monthsInYear: Int
  var inLeapYear: Bool
}

extension ISODate {
  /// CalendarISOToDate: the date in a calendar by its canonical name.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendarisotodate>
  func calendarDate(_ calendar: String) -> CalendarDateRecord {
    guard let system = CalendarSystem(calendar) else {
      let week = isoWeek
      return CalendarDateRecord(
        year: year, month: month, monthCode: monthCode, day: day, dayOfWeek: dayOfWeek,
        dayOfYear: dayOfYear, weekOfYear: week.week, yearOfWeek: week.year,
        daysInMonth: daysInMonth, daysInYear: daysInYear, monthsInYear: 12,
        inLeapYear: Self.isLeapYear(year))
    }
    let date = system.date(epochDays: epochDays)
    return CalendarDateRecord(
      era: date.era, eraYear: date.eraYear, year: date.year, month: date.month,
      monthCode: date.monthCode.description, day: date.day, dayOfWeek: dayOfWeek,
      dayOfYear: date.dayOfYear, daysInMonth: date.daysInMonth, daysInYear: date.daysInYear,
      monthsInYear: date.monthsInYear, inLeapYear: date.inLeapYear)
  }
}
