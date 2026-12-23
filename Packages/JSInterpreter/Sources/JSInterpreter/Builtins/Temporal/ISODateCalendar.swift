/// What the ISO 8601 calendar says of a date: CalendarISOToDate's fields.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendarisotodate>
extension ISODate {
  /// The month code, "M01" to "M12".
  var monthCode: String { "M" + (month < 10 ? "0" : "") + String(month) }

  /// The day of the week, 1 for Monday to 7 for Sunday.
  var dayOfWeek: Int {
    // 1970-01-01 was a Thursday.
    let days = (epochDays + 3) % 7
    return (days < 0 ? days + 7 : days) + 1
  }

  /// The day of the year, from 1.
  var dayOfYear: Int { epochDays - ISODate(year: year, month: 1, day: 1).epochDays + 1 }

  var daysInMonth: Int { Self.daysInMonth(year: year, month: month) }

  var daysInYear: Int { Self.isLeapYear(year) ? 366 : 365 }

  /// The ISO 8601 week of the year and the year that week belongs to.
  var isoWeek: (week: Int, year: Int) {
    let week = (dayOfYear - dayOfWeek + 10) / 7
    if week < 1 { return (Self.weeksInYear(year - 1), year - 1) }
    if week > Self.weeksInYear(year) { return (1, year + 1) }
    return (week, year)
  }

  /// RegulateISODate: the date with its month and day clamped to their
  /// ranges when `isConstrained`, or nil when it is invalid otherwise.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-regulateisodate>
  static func regulated(year: Int, month: Int, day: Int, isConstrained: Bool) -> ISODate? {
    guard isConstrained else {
      let date = ISODate(year: year, month: month, day: day)
      return date.isValid ? date : nil
    }
    let clampedMonth = min(max(month, 1), 12)
    let clampedDay = min(max(day, 1), daysInMonth(year: year, month: clampedMonth))
    return ISODate(year: year, month: clampedMonth, day: clampedDay)
  }

  /// The ISO weeks in a year: 53 when it starts on a Thursday, or on a
  /// Wednesday in a leap year.
  private static func weeksInYear(_ year: Int) -> Int {
    let firstDay = ISODate(year: year, month: 1, day: 1).dayOfWeek
    return firstDay == 4 || (firstDay == 3 && isLeapYear(year)) ? 53 : 52
  }
}
