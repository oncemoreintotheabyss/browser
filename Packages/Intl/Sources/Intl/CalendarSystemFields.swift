/// A calendar's fields to an ISO date: a full date, or a month and day.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-nonisocalendardatetoiso>
extension CalendarSystem {
  /// NonISOCalendarDateToISO: the day, counted since 1970-01-01, of
  /// resolved fields, or nil when `overflow` rejects them or the year is
  /// far outside Temporal's range.
  public func epochDays(
    year: Int, month: Int, monthCode: MonthCode?, day: Int, overflow: CalendarOverflow
  ) -> Int? {
    guard (-300_000...300_000).contains(year) else { return nil }
    if let monthCode, overflow == .reject, !yearContains(monthCode, year: year) { return nil }
    let layout = years.year(year)
    if overflow == .reject, month > layout.months.count { return nil }
    let resolvedMonth = min(month, layout.months.count)
    let daysInMonth = layout.months[resolvedMonth - 1].length
    if overflow == .reject, day > daysInMonth { return nil }
    return layout.months[resolvedMonth - 1].start + min(day, daysInMonth) - 1
  }

  /// NonISOMonthDayToISOReferenceDate for fields with a year: the
  /// reference day of the month and day they name, or nil when `overflow`
  /// rejects them or the year is far outside Temporal's range.
  public func referenceEpochDays(
    year: Int, month: Int, monthCode: MonthCode?, day: Int, overflow: CalendarOverflow
  ) -> Int? {
    let limits = Self.isoLimits
    guard (-300_000...300_000).contains(year), years.year(year).start <= limits.upperBound,
      years.year(year + 1).start > limits.lowerBound
    else { return nil }
    let layout = years.year(year)
    if overflow == .reject, month > layout.months.count { return nil }
    let resolvedMonth = min(month, layout.months.count)
    var code = layout.months[resolvedMonth - 1].code
    if let monthCode {
      if overflow == .reject, !yearContains(monthCode, year: year) { return nil }
      code = constrained(monthCode, year: year)
    }
    let daysInMonth = layout.months[resolvedMonth - 1].length
    if overflow == .reject, day > daysInMonth { return nil }
    return referenceEpochDays(code, day: min(day, daysInMonth), overflow: overflow)
  }

  /// NonISOMonthDayToISOReferenceDate for fields without a year.
  public func referenceEpochDays(monthCode: MonthCode, day: Int, overflow: CalendarOverflow)
    -> Int?
  {
    let daysInMonth = isChinese ? 30 : longestMonth(monthCode)
    if overflow == .reject, day > daysInMonth { return nil }
    return referenceEpochDays(monthCode, day: min(day, daysInMonth), overflow: overflow)
  }

  /// The ISO dates Temporal allows, -271821-04-19 to +275760-09-13, in
  /// days since 1970-01-01.
  static let isoLimits =
    ISOCalendarDays.epochDays(
      year: -271_821, month: 4, day: 19)...ISOCalendarDays.epochDays(
      year: 275_760, month: 9, day: 13)
}
