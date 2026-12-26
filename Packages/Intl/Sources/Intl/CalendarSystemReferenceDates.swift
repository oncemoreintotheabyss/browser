import Synchronization

/// The reference days of a month and day without a year.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-nonisomonthdaytoisoreferencedate>
extension CalendarSystem {
  /// Steps 6 to 8 of NonISOMonthDayToISOReferenceDate: the latest day
  /// with the month code and day from 1900 to 1972, or else the earliest
  /// from 1973 to 2035; nil when there is none, or when the Chinese
  /// calendars' table has none and `overflow` rejects it.
  func referenceEpochDays(_ code: MonthCode, day: Int, overflow: CalendarOverflow) -> Int? {
    var code = code
    if isChinese, !Self.chineseHasReference(code, day: day) {
      if overflow == .reject { return nil }
      code = MonthCode(number: code.number, isLeap: false)
    }
    let latest = Self.referenceLatest
    for year in yearsOverlapping(latest).reversed() {
      if let found = epochDays(code, day: day, year: year), latest.contains(found) { return found }
    }
    let earliest = Self.referenceEarliest
    for year in yearsOverlapping(earliest) {
      if let found = epochDays(code, day: day, year: year), earliest.contains(found) {
        return found
      }
    }
    return nil
  }

  /// The most days the month with a code has in any year from 1900 to
  /// 2035, worked out once per calendar.
  func longestMonth(_ code: MonthCode) -> Int {
    if let found = Self.longestMonths.withLock({ $0[identifier] }) { return found[code] ?? 0 }
    var longest: [MonthCode: Int] = [:]
    for year in yearsOverlapping(
      Self.referenceLatest.lowerBound...Self.referenceEarliest.upperBound)
    {
      for month in years.year(year).months {
        longest[month.code] = max(longest[month.code] ?? 0, month.length)
      }
    }
    Self.longestMonths.withLock { $0[identifier] = longest }
    return longest[code] ?? 0
  }

  var isChinese: Bool { identifier == "chinese" || identifier == "dangi" }

  private func epochDays(_ code: MonthCode, day: Int, year: Int) -> Int? {
    guard let month = years.year(year).months.first(where: { $0.code == code }),
      day <= month.length
    else { return nil }
    return month.start + day - 1
  }

  private func yearsOverlapping(_ days: ClosedRange<Int>) -> ClosedRange<Int> {
    years.year(containing: days.lowerBound)...years.year(containing: days.upperBound)
  }

  private static let longestMonths = Mutex<[String: [MonthCode: Int]]>([:])

  /// 1900-01-01 to 1972-12-31, in days since 1970-01-01.
  static let referenceLatest =
    ISOCalendarDays.epochDays(
      year: 1900, month: 1, day: 1)...ISOCalendarDays.epochDays(
      year: 1972, month: 12, day: 31)

  /// 1973-01-01 to 2035-12-31, in days since 1970-01-01.
  static let referenceEarliest =
    ISOCalendarDays.epochDays(
      year: 1973, month: 1, day: 1)...ISOCalendarDays.epochDays(
      year: 2035, month: 12, day: 31)

  /// Whether Table 6 gives the Chinese calendars a reference year for a
  /// month code and day: not for `M01L` and `M12L`, and not for the 30th
  /// of `M01L`, `M02L`, and `M08L` to `M12L`.
  ///
  /// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#table-chinese-dangi-iso-reference-years>
  static func chineseHasReference(_ code: MonthCode, day: Int) -> Bool {
    guard code.isLeap else { return true }
    if code.number == 1 || code.number == 12 { return false }
    return day < 30 || !(code.number == 2 || code.number >= 8)
  }
}
