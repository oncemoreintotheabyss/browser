/// Days of the proleptic Gregorian calendar, counted since 1970-01-01.
enum ISOCalendarDays {
  static func isLeapYear(_ year: Int) -> Bool {
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
  }

  static func daysInMonth(year: Int, month: Int) -> Int {
    switch month {
    case 2: isLeapYear(year) ? 29 : 28
    case 4, 6, 9, 11: 30
    default: 31
    }
  }

  /// The days from 1970-01-01 to a date, by Howard Hinnant's
  /// days_from_civil.
  static func epochDays(year: Int, month: Int, day: Int) -> Int {
    let shiftedYear = month <= 2 ? year - 1 : year
    let era = (shiftedYear >= 0 ? shiftedYear : shiftedYear - 399) / 400
    let yearOfEra = shiftedYear - era * 400
    let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
    let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
    return era * 146_097 + dayOfEra - 719_468
  }

  /// The year a day falls in, by Howard Hinnant's civil_from_days.
  static func year(containing epochDays: Int) -> Int {
    let days = epochDays + 719_468
    let era = (days >= 0 ? days : days - 146_096) / 146_097
    let dayOfEra = days - era * 146_097
    let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146_096) / 365
    let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
    let shiftedMonth = (5 * dayOfYear + 2) / 153
    return yearOfEra + era * 400 + (shiftedMonth >= 10 ? 1 : 0)
  }
}

/// The years of a calendar whose months and days are the ISO 8601
/// calendar's, its arithmetic year the ISO year less an offset.
struct ISOCalendarYears: CalendarYears {
  /// The ISO year of the calendar's year 0.
  let epochYear: Int

  func year(_ year: Int) -> CalendarYear {
    let isoYear = year + epochYear
    let months = (1...12).map { month in
      CalendarYear.Month(
        start: ISOCalendarDays.epochDays(year: isoYear, month: month, day: 1),
        length: ISOCalendarDays.daysInMonth(year: isoYear, month: month),
        code: MonthCode(number: month, isLeap: false))
    }
    return CalendarYear(months: months)
  }

  func year(containing epochDays: Int) -> Int {
    ISOCalendarDays.year(containing: epochDays) - epochYear
  }
}
