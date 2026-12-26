/// The years of the Coptic calendar and the two Ethiopic ones, which share
/// its months and leap years and number its years from other epochs:
/// twelve months of 30 days and a thirteenth of 5, or 6 in a year one
/// before a multiple of four.
///
/// Calendrical Calculations, section 4.1: fixed-from-coptic and
/// coptic-from-fixed.
struct CopticCalendarYears: CalendarYears {
  /// How many years the calendar's year numbers run ahead of the Coptic
  /// calendar's: 276 for the Ethiopic Amete Mihret years.
  let yearsAfterCoptic: Int

  /// The first day of Coptic year 1: 0284-08-29, the same day in the
  /// Julian calendar as in the proleptic Gregorian one.
  private static let epoch = ISOCalendarDays.epochDays(year: 284, month: 8, day: 29)

  func year(_ year: Int) -> CalendarYear {
    let copticYear = year - yearsAfterCoptic
    let start = Self.start(of: copticYear)
    let lastMonthLength = Self.modulo(copticYear, 4) == 3 ? 6 : 5
    let months = (1...13).map { month in
      CalendarYear.Month(
        start: start + 30 * (month - 1), length: month == 13 ? lastMonthLength : 30,
        code: MonthCode(number: month, isLeap: false))
    }
    return CalendarYear(months: months)
  }

  func year(containing epochDays: Int) -> Int {
    var copticYear = Self.floorDivide(4 * (epochDays - Self.epoch) + 1463, 1461)
    while epochDays < Self.start(of: copticYear) { copticYear -= 1 }
    while epochDays >= Self.start(of: copticYear + 1) { copticYear += 1 }
    return copticYear + yearsAfterCoptic
  }

  /// The first day of a Coptic year, in days since 1970-01-01.
  private static func start(of copticYear: Int) -> Int {
    epoch + 365 * (copticYear - 1) + floorDivide(copticYear, 4)
  }

  private static func floorDivide(_ value: Int, _ divisor: Int) -> Int {
    value >= 0 ? value / divisor : (value - divisor + 1) / divisor
  }

  private static func modulo(_ value: Int, _ divisor: Int) -> Int {
    value - floorDivide(value, divisor) * divisor
  }
}
