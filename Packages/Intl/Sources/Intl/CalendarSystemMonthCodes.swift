/// A calendar's month codes: which it has, which a year has, and where.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-isvalidmonthcodeforcalendar>
extension CalendarSystem {
  /// IsValidMonthCodeForCalendar: `M01` to `M12`, `M13` in the Coptic and
  /// Ethiopian calendars, any leap month in the Chinese and Korean ones,
  /// and `M05L` in the Hebrew one.
  public func isValidMonthCode(_ code: MonthCode) -> Bool {
    switch (code.number, code.isLeap) {
    case (1...12, false): true
    case (13, false): ["coptic", "ethioaa", "ethiopic"].contains(identifier)
    case (1...12, true):
      ["chinese", "dangi"].contains(identifier) || (identifier == "hebrew" && code.number == 5)
    default: false
    }
  }

  /// YearContainsMonthCode, for a month code the calendar has.
  public func yearContains(_ code: MonthCode, year: Int) -> Bool {
    years.year(year).months.contains { $0.code == code }
  }

  /// ConstrainMonthCode with CONSTRAIN: a month code the calendar has, or
  /// the common month a leap month the year does not have stands for, the
  /// month before it in the Chinese calendars and Adar in the Hebrew one.
  public func constrained(_ code: MonthCode, year: Int) -> MonthCode {
    guard !yearContains(code, year: year) else { return code }
    if identifier == "hebrew" { return MonthCode(number: 6, isLeap: false) }
    return MonthCode(number: code.number, isLeap: false)
  }

  /// MonthCodeToOrdinal, for a month code the year has.
  public func ordinal(of code: MonthCode, year: Int) -> Int {
    (years.year(year).months.firstIndex { $0.code == code } ?? 0) + 1
  }
}
