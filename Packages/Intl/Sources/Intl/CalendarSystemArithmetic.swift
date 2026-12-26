/// Adding to a date of a calendar, and balancing its integers.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-nonisodateadd>
extension CalendarSystem {
  /// BalanceNonISODate: a month or day out of its range carried into the
  /// next larger unit.
  public func balanced(_ integers: CalendarIntegers) -> CalendarIntegers {
    var year = integers.year
    var month = integers.month
    while month <= 0 {
      year -= 1
      month += monthsInYear(year)
    }
    var layout = years.year(year)
    while month > layout.months.count {
      month -= layout.months.count
      year += 1
      layout = years.year(year)
    }
    var day = integers.day
    while day <= 0 {
      month -= 1
      if month == 0 {
        year -= 1
        layout = years.year(year)
        month = layout.months.count
      }
      day += layout.months[month - 1].length
    }
    while day > layout.months[month - 1].length {
      day -= layout.months[month - 1].length
      month += 1
      if month > layout.months.count {
        year += 1
        layout = years.year(year)
        month = 1
      }
    }
    return CalendarIntegers(year: year, month: month, day: day)
  }

  /// NonISODateAdd, without its check of the ISO date's limits: the day,
  /// counted since 1970-01-01, a duration from another, or nil when
  /// `overflow` rejects the month or day it lands on.
  public func adding(_ duration: CalendarDuration, to start: Int, overflow: CalendarOverflow)
    -> Int?
  {
    let parts = date(epochDays: start)
    let year = parts.year + duration.years
    let code = constrained(parts.monthCode, year: year)
    if overflow == .reject, code != parts.monthCode { return nil }
    let month = ordinal(of: code, year: year)
    let endOfMonth = balanced(
      CalendarIntegers(year: year, month: month + duration.months + 1, day: 0))
    if overflow == .reject, parts.day > endOfMonth.day { return nil }
    let day = min(parts.day, endOfMonth.day) + 7 * duration.weeks + duration.days
    let result = balanced(
      CalendarIntegers(year: endOfMonth.year, month: endOfMonth.month, day: day))
    return epochDays(year: result.year, month: result.month, day: result.day)
  }
}
