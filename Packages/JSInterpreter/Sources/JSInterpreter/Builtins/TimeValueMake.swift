import JSNumerics

/// The operations of ECMA-262 section 21.4.1 that put a time value together.
extension TimeValue {
  /// The largest time value's magnitude: 100,000,000 days.
  static let maximumTime = 8.64e15

  /// MakeTime ( hour, min, sec, ms ), with IEEE arithmetic as the
  /// specification asks.
  ///
  /// ECMA-262 section 21.4.1.27: <https://tc39.es/ecma262/#sec-maketime>
  static func makeTime(
    hour: Double, minute: Double, second: Double, millisecond: Double
  ) -> Double {
    guard hour.isFinite, minute.isFinite, second.isFinite, millisecond.isFinite else { return .nan }
    let hours = toIntegerOrInfinity(hour) * msPerHour
    let minutes = toIntegerOrInfinity(minute) * msPerMinute
    let seconds = toIntegerOrInfinity(second) * msPerSecond
    return hours + minutes + seconds + toIntegerOrInfinity(millisecond)
  }

  /// MakeDay ( year, month, date ): the day number of the first of the
  /// month, plus `date - 1`.
  ///
  /// ECMA-262 section 21.4.1.28: <https://tc39.es/ecma262/#sec-makeday>
  static func makeDay(year: Double, month: Double, date: Double) -> Double {
    guard year.isFinite, month.isFinite, date.isFinite else { return .nan }
    let wholeMonth = toIntegerOrInfinity(month)
    let resolvedYear = toIntegerOrInfinity(year) + (wholeMonth / 12).rounded(.down)
    // Far past any time value; the days of such a year are not exact in a
    // Double anyway.
    guard abs(resolvedYear) <= 400_000 else { return .nan }
    let monthInYear = Int(modulo(wholeMonth, 12))
    let leapDay = monthInYear >= 2 && isLeapYear(resolvedYear) ? 1.0 : 0
    let firstOfMonth = dayFromYear(resolvedYear) + Double(daysBeforeMonth[monthInYear]) + leapDay
    return firstOfMonth + toIntegerOrInfinity(date) - 1
  }

  /// MakeDate ( day, time ).
  ///
  /// ECMA-262 section 21.4.1.29: <https://tc39.es/ecma262/#sec-makedate>
  static func makeDate(day: Double, time: Double) -> Double {
    guard day.isFinite, time.isFinite else { return .nan }
    let date = day * msPerDay + time
    return date.isFinite ? date : .nan
  }

  /// MakeDate of MakeDay and MakeTime of seven fields: year, month from 0,
  /// date, hours, minutes, seconds, and milliseconds.
  static func makeDate(fields: [Double]) -> Double {
    let day = makeDay(year: fields[0], month: fields[1], date: fields[2])
    let time = makeTime(
      hour: fields[3], minute: fields[4], second: fields[5], millisecond: fields[6])
    return makeDate(day: day, time: time)
  }

  /// MakeFullYear ( year ): years 0 to 99 are 1900 to 1999.
  ///
  /// ECMA-262 section 21.4.1.30: <https://tc39.es/ecma262/#sec-makefullyear>
  static func makeFullYear(_ year: Double) -> Double {
    guard !year.isNaN else { return .nan }
    let truncated = toIntegerOrInfinity(year)
    return (0...99).contains(truncated) ? 1900 + truncated : truncated
  }

  /// TimeClip ( time ).
  ///
  /// ECMA-262 section 21.4.1.31: <https://tc39.es/ecma262/#sec-timeclip>
  static func timeClip(_ time: Double) -> Double {
    guard time.isFinite, abs(time) <= maximumTime else { return .nan }
    return toIntegerOrInfinity(time)
  }
}
