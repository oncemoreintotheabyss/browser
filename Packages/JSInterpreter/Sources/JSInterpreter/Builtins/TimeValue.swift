/// The time value operations of ECMA-262 section 21.4.1: a time value is
/// milliseconds since the epoch, a Double, and these take it apart.
///
/// ECMA-262 section 21.4.1: <https://tc39.es/ecma262/#sec-time-values-and-time-range>
enum TimeValue {
  static let msPerSecond = 1000.0
  static let msPerMinute = 60_000.0
  static let msPerHour = 3_600_000.0
  static let msPerDay = 86_400_000.0
  /// The days before the first of each month in a common year.
  static let daysBeforeMonth = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]

  /// Day ( t ).
  static func day(_ time: Double) -> Double { (time / msPerDay).rounded(.down) }

  /// TimeWithinDay ( t ).
  static func timeWithinDay(_ time: Double) -> Double { modulo(time, msPerDay) }

  /// DaysInYear ( y ).
  static func daysInYear(_ year: Double) -> Double { isLeapYear(year) ? 366 : 365 }

  static func isLeapYear(_ year: Double) -> Bool {
    modulo(year, 4) == 0 && (modulo(year, 100) != 0 || modulo(year, 400) == 0)
  }

  /// The number of days in a month of a year, the month counted from 1.
  static func daysInMonth(_ year: Double, _ month: Double) -> Double {
    if month == 2 { return isLeapYear(year) ? 29 : 28 }
    return [4, 6, 9, 11].contains(month) ? 30 : 31
  }

  /// DayFromYear ( y ).
  static func dayFromYear(_ year: Double) -> Double {
    365 * (year - 1970) + ((year - 1969) / 4).rounded(.down)
      - ((year - 1901) / 100).rounded(.down) + ((year - 1601) / 400).rounded(.down)
  }

  /// TimeFromYear ( y ).
  static func timeFromYear(_ year: Double) -> Double { msPerDay * dayFromYear(year) }

  /// YearFromTime ( t ): the largest year whose start is not after `t`.
  static func yearFromTime(_ time: Double) -> Double {
    var year = (time / (msPerDay * 365.2425)).rounded(.down) + 1970
    while timeFromYear(year) > time { year -= 1 }
    while timeFromYear(year + 1) <= time { year += 1 }
    return year
  }

  /// DayWithinYear ( t ).
  static func dayWithinYear(_ time: Double) -> Double {
    day(time) - dayFromYear(yearFromTime(time))
  }

  /// MonthFromTime ( t ), from 0 for January.
  static func monthFromTime(_ time: Double) -> Double {
    let dayInYear = Int(dayWithinYear(time))
    let leapDay = isLeapYear(yearFromTime(time)) ? 1 : 0
    var month = 11
    while month > 0, dayInYear < daysBeforeMonth[month] + (month >= 2 ? leapDay : 0) {
      month -= 1
    }
    return Double(month)
  }

  /// DateFromTime ( t ), from 1.
  static func dateFromTime(_ time: Double) -> Double {
    let month = Int(monthFromTime(time))
    let leapDay = month >= 2 && isLeapYear(yearFromTime(time)) ? 1.0 : 0
    return dayWithinYear(time) - Double(daysBeforeMonth[month]) - leapDay + 1
  }

  /// WeekDay ( t ), from 0 for Sunday.
  static func weekDay(_ time: Double) -> Double { modulo(day(time) + 4, 7) }

  /// HourFromTime ( t ).
  static func hourFromTime(_ time: Double) -> Double {
    modulo((time / msPerHour).rounded(.down), 24)
  }

  /// MinFromTime ( t ).
  static func minuteFromTime(_ time: Double) -> Double {
    modulo((time / msPerMinute).rounded(.down), 60)
  }

  /// SecFromTime ( t ).
  static func secondFromTime(_ time: Double) -> Double {
    modulo((time / msPerSecond).rounded(.down), 60)
  }

  /// msFromTime ( t ).
  static func millisecondFromTime(_ time: Double) -> Double { modulo(time, msPerSecond) }

  /// The mathematical `x modulo y`: the result has the sign of `y`, and is
  /// never -0.
  static func modulo(_ value: Double, _ divisor: Double) -> Double {
    let remainder = value.truncatingRemainder(dividingBy: divisor)
    return (remainder < 0 ? remainder + divisor : remainder) + 0
  }
}
