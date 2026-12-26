import Foundation

/// The years of a calendar Foundation computes: each year's first day from
/// Foundation, and its months by their lengths and month numbers there.
struct FoundationCalendarYears: CalendarYears {
  /// How a calendar's arithmetic year maps to Foundation's era and year.
  enum Reckoning: Sendable {
    /// Foundation's year is the arithmetic year, in era 0.
    case plain
    /// Era 1 from year 1, and era 0 counting back from 1 at the
    /// arithmetic year 0, as Foundation's Coptic calendar counts.
    case backwardEra
    /// Era 1 from year 1, and era 0 counting on to `offset` at the
    /// arithmetic year 0, as Foundation's Ethiopian calendar counts.
    case forwardEra(offset: Int)
    /// Sixty-year cycles as eras, cycle 1 starting in 2637 BCE, as
    /// Foundation's Chinese calendars count.
    case cycles
    /// Months numbered 1 to 13 with 6 for the leap month, Adar I, and no
    /// 6 in a common year, as the Hebrew calendar numbers them.
    case hebrew
  }

  let calendar: Calendar
  let reckoning: Reckoning

  init(_ identifier: Calendar.Identifier, _ reckoning: Reckoning) {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    self.calendar = calendar
    self.reckoning = reckoning
  }

  func year(_ year: Int) -> CalendarYear {
    let end = start(of: year + 1)
    var months: [CalendarYear.Month] = []
    var day = start(of: year)
    while day < end {
      let date = Self.date(day)
      let length = calendar.range(of: .day, in: .month, for: date)?.count ?? 30
      months.append(CalendarYear.Month(start: day, length: length, code: monthCode(of: date)))
      day += length
    }
    return CalendarYear(months: months)
  }

  func year(containing epochDays: Int) -> Int {
    let components = calendar.dateComponents([.era, .year], from: Self.date(epochDays))
    var year = arithmeticYear(era: components.era ?? 0, year: components.year ?? 0)
    while epochDays < start(of: year) { year -= 1 }
    while epochDays >= start(of: year + 1) { year += 1 }
    return year
  }

  /// The first day of an arithmetic year, in days since 1970-01-01.
  private func start(of year: Int) -> Int {
    var components = foundationYear(year)
    components.month = 1
    components.day = 1
    components.isLeapMonth = false
    guard let date = calendar.date(from: components) else { return 0 }
    return Int((date.timeIntervalSince1970 / 86_400).rounded(.down))
  }

  private func foundationYear(_ year: Int) -> DateComponents {
    let eraAndYear: (era: Int, year: Int)
    switch reckoning {
    case .plain, .hebrew: eraAndYear = (0, year)
    case .backwardEra: eraAndYear = year >= 1 ? (1, year) : (0, 1 - year)
    case .forwardEra(let offset): eraAndYear = year >= 1 ? (1, year) : (0, year + offset)
    case .cycles:
      eraAndYear = (Self.floorDivide(year + 2636, 60) + 1, Self.modulo(year + 2636, 60) + 1)
    }
    return DateComponents(era: eraAndYear.era, year: eraAndYear.year)
  }

  private func arithmeticYear(era: Int, year: Int) -> Int {
    switch reckoning {
    case .plain, .hebrew: year
    case .backwardEra: era == 1 ? year : 1 - year
    case .forwardEra(let offset): era == 1 ? year : year - offset
    case .cycles: (era - 1) * 60 + year - 2637
    }
  }

  private func monthCode(of date: Date) -> MonthCode {
    let components = calendar.dateComponents([.month, .isLeapMonth], from: date)
    let month = components.month ?? 1
    guard case .hebrew = reckoning else {
      return MonthCode(number: month, isLeap: components.isLeapMonth ?? false)
    }
    if month == 6 { return MonthCode(number: 5, isLeap: true) }
    return MonthCode(number: month > 6 ? month - 1 : month, isLeap: false)
  }

  private static func date(_ epochDays: Int) -> Date {
    Date(timeIntervalSince1970: Double(epochDays) * 86_400)
  }

  private static func floorDivide(_ value: Int, _ divisor: Int) -> Int {
    value >= 0 ? value / divisor : (value - divisor + 1) / divisor
  }

  private static func modulo(_ value: Int, _ divisor: Int) -> Int {
    value - floorDivide(value, divisor) * divisor
  }
}
