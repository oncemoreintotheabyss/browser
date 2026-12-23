/// An ISO Date Record: a year, a month from 1, and a day from 1 in the
/// ISO 8601 calendar, not necessarily valid.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-iso-date-records>
struct ISODate: Equatable, Comparable {
  var year: Int
  var month: Int
  var day: Int

  /// IsValidISODate.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isvalidisodate>
  var isValid: Bool {
    (1...12).contains(month) && day >= 1 && day <= Self.daysInMonth(year: year, month: month)
  }

  /// ISODateToEpochDays: days from 1970-01-01, exactly for any year; the
  /// day may be past the end of its month, or before its start.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetoepochdays>
  var epochDays: Int {
    // Howard Hinnant's days_from_civil, in 400-year eras of 146,097 days
    // with each year starting in March.
    let year = month <= 2 ? self.year - 1 : self.year
    let era = (year >= 0 ? year : year - 399) / 400
    let yearOfEra = year - era * 400
    let dayOfYear = (153 * ((month + 9) % 12) + 2) / 5 + day - 1
    let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
    return era * 146_097 + dayOfEra - 719_468
  }

  init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }

  /// The date `epochDays` days from 1970-01-01.
  init(epochDays: Int) {
    // Hinnant's civil_from_days.
    let shifted = epochDays + 719_468
    let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
    let dayOfEra = shifted - era * 146_097
    let yearOfEra =
      (dayOfEra - dayOfEra / 1_460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
    let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
    let shiftedMonth = (5 * dayOfYear + 2) / 153
    month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
    day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
    year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
  }

  /// BalanceISODate: the valid date a month's day, however far outside
  /// the month, falls on.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-balanceisodate>
  init(year: Int, month: Int, balancingDay day: Int) {
    self.init(epochDays: ISODate(year: year, month: month, day: 1).epochDays + day - 1)
  }

  /// BalanceISOYearMonth: the year and month a month count past `year`
  /// falls in, with day 1.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-balanceisoyearmonth>
  init(year: Int, balancingMonth month: Int) {
    let monthIndex = month - 1
    let yearDelta = monthIndex >= 0 ? monthIndex / 12 : (monthIndex - 11) / 12
    self.init(year: year + yearDelta, month: monthIndex - yearDelta * 12 + 1, day: 1)
  }

  /// ISODateWithinLimits: the date's noon is within a day of the range of
  /// instants, from -271821-04-19 to +275760-09-13.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatewithinlimits>
  var isWithinLimits: Bool {
    guard abs(year) <= 275_761 else { return false }
    return (-100_000_001...100_000_000).contains(epochDays)
  }

  /// CompareISODate's order.
  static func < (lhs: ISODate, rhs: ISODate) -> Bool {
    (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
  }

  /// ISODaysInMonth.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodaysinmonth>
  static func daysInMonth(year: Int, month: Int) -> Int {
    switch month {
    case 4, 6, 9, 11: return 30
    case 2: return isLeapYear(year) ? 29 : 28
    default: return 31
    }
  }

  /// MathematicalInLeapYear in the proleptic Gregorian calendar.
  static func isLeapYear(_ year: Int) -> Bool {
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
  }
}
