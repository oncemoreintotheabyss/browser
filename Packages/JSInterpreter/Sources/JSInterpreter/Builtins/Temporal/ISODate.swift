/// An ISO Date Record: a year, a month from 1, and a day from 1 in the
/// ISO 8601 calendar, not necessarily valid.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-iso-date-records>
struct ISODate: Equatable {
  var year: Int
  var month: Int
  var day: Int

  /// IsValidISODate.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isvalidisodate>
  var isValid: Bool {
    (1...12).contains(month) && day >= 1 && day <= Self.daysInMonth(year: year, month: month)
  }

  /// ISODateToEpochDays: days from 1970-01-01, for a year within the
  /// ±400,000 that MakeDay computes.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetoepochdays>
  var epochDays: Int {
    Int(TimeValue.makeDay(year: Double(year), month: Double(month - 1), date: Double(day)))
  }

  /// ISODaysInMonth.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodaysinmonth>
  static func daysInMonth(year: Int, month: Int) -> Int {
    switch month {
    case 4, 6, 9, 11: return 30
    case 2: return TimeValue.isLeapYear(Double(year)) ? 29 : 28
    default: return 31
    }
  }
}
