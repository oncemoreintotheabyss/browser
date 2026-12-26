import Foundation

/// A calendar other than the ISO 8601 one, as Temporal reckons in it: its
/// years, months, and days by Foundation's calendars, and its eras and
/// month codes by the Intl era and monthCode proposal.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-abstract-operations-for-calendar-calculations>
public struct CalendarSystem: Sendable {
  /// The calendar's canonical BCP 47 name, such as `hebrew`.
  public let identifier: String
  let years: any CalendarYears
  /// The eras, the one dates from the epoch on fall in first; empty for a
  /// calendar without eras.
  let eras: [CalendarEra]
  /// Whether a year is leap by having more months than 12, rather than by
  /// having more days than `commonYearDays`.
  let isLunisolar: Bool
  let commonYearDays: Int

  /// The calendar a canonical BCP 47 name names, or nil for the ISO 8601
  /// calendar and for a name that is not one of Table 1's.
  public init?(_ identifier: String) {
    guard let definition = Self.definitions[identifier] else { return nil }
    self.identifier = identifier
    years = definition.years
    eras = definition.eras
    isLunisolar = definition.isLunisolar
    commonYearDays = definition.commonYearDays
  }

  /// CalendarISOToDate for a day, counted since 1970-01-01.
  public func date(epochDays: Int) -> CalendarDate {
    let year = years.year(containing: epochDays)
    let layout = years.year(year)
    let month = layout.month(containing: epochDays) ?? 1
    let monthLayout = layout.months[month - 1]
    let era = era(year: year, epochDays: epochDays)
    return CalendarDate(
      era: era?.name, eraYear: era?.eraYear(of: year), year: year, month: month,
      monthCode: monthLayout.code, day: epochDays - monthLayout.start + 1,
      dayOfYear: epochDays - layout.start + 1, daysInMonth: monthLayout.length,
      daysInYear: layout.dayCount, monthsInYear: layout.months.count,
      inLeapYear: isLeap(layout))
  }

  /// CalendarIntegersToISO: the day, counted since 1970-01-01, of an
  /// arithmetic year, ordinal month, and day, or nil when they are not a
  /// date of the calendar.
  public func epochDays(year: Int, month: Int, day: Int) -> Int? {
    let months = years.year(year).months
    guard months.indices.contains(month - 1), day >= 1, day <= months[month - 1].length else {
      return nil
    }
    return months[month - 1].start + day - 1
  }

  /// CalendarMonthsInYear.
  public func monthsInYear(_ year: Int) -> Int { years.year(year).months.count }

  /// CalendarDaysInMonth for a month that the year has.
  public func daysInMonth(year: Int, month: Int) -> Int {
    years.year(year).months[month - 1].length
  }

  private func isLeap(_ year: CalendarYear) -> Bool {
    isLunisolar ? year.months.count > 12 : year.dayCount > commonYearDays
  }
}
