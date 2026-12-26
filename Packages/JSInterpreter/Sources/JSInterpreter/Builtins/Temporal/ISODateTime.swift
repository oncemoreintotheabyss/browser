/// An ISO Date-Time Record: a date and a time of day, with no time zone.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-iso-date-time-records>
struct ISODateTime: Equatable, Comparable {
  var date: ISODate
  var time = TimeRecord()

  /// GetUTCEpochNanoseconds: the exact time the date-time names in UTC.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getutcepochnanoseconds>
  var epochNanoseconds: Int128 {
    Int128(date.epochDays) * TemporalUnit.day.nanoseconds + time.nanosecondsSinceMidnight
  }

  /// ISODateTimeWithinLimits: within a day of the range of instants,
  /// exclusive.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetimewithinlimits>
  var isWithinLimits: Bool {
    guard abs(date.year) <= 275_761 else { return false }
    let day = TemporalUnit.day.nanoseconds
    return epochNanoseconds.magnitude < (EpochNanoseconds.maximum + day).magnitude
  }

  /// CompareISODateTime's order.
  static func < (lhs: ISODateTime, rhs: ISODateTime) -> Bool {
    if lhs.date != rhs.date { return lhs.date < rhs.date }
    return lhs.time.nanosecondsSinceMidnight < rhs.time.nanosecondsSinceMidnight
  }

  /// AddTime and BalanceISODateTime: the date-time `nanoseconds` later,
  /// the days carried into the date.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-balanceisodatetime>
  func adding(nanoseconds: Int128) -> ISODateTime {
    let total = time.nanosecondsSinceMidnight + nanoseconds
    let days = JSRuntime.floorDivide(total, TemporalUnit.day.nanoseconds)
    return ISODateTime(
      date: ISODate(epochDays: date.epochDays + Int(days)), time: TimeRecord(wrapping: total))
  }

  /// RoundISODateTime: the time rounded to `increment` nanoseconds, a
  /// whole day rounded up into the date.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-roundisodatetime>
  func rounded(toIncrement increment: Int128, mode: RoundingMode) -> ISODateTime {
    let rounded = mode.round(time.nanosecondsSinceMidnight, toIncrement: increment)
    return ISODateTime(date: date, time: TimeRecord()).adding(nanoseconds: rounded)
  }

  /// DifferenceISODateTime: the calendar's difference in date units, at
  /// most `largestUnit`, and the time between, of the same sign.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differenceisodatetime>
  func until(_ other: ISODateTime, largestUnit: TemporalUnit, calendar: String = "iso8601")
    -> InternalDuration
  {
    let day = TemporalUnit.day.nanoseconds
    var time = other.time.nanosecondsSinceMidnight - self.time.nanosecondsSinceMidnight
    let timeSign = time.signum()
    let dateSign: Int128 = date == other.date ? 0 : date < other.date ? -1 : 1
    var adjusted = other.date
    if timeSign != 0, timeSign == dateSign {
      adjusted = ISODate(epochDays: adjusted.epochDays + Int(timeSign))
      time -= timeSign * day
    }
    let dateLargestUnit = min(largestUnit, .day)
    var dateDifference = date.until(adjusted, largestUnit: dateLargestUnit, calendar: calendar)
    if largestUnit != dateLargestUnit {
      time += Int128(dateDifference.days) * day
      dateDifference.days = 0
    }
    return InternalDuration(date: dateDifference, time: time)
  }

  /// ISODateTimeToString: the date, "T", the time to the precision asked
  /// for, and the calendar annotation `showCalendar` asks for.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetimetostring>
  func string(
    digits: Int?, showsSeconds: Bool = true, showCalendar: String = "auto",
    calendar: String = "iso8601"
  ) -> String {
    date.string(showCalendar: "never") + "T"
      + time.string(digits: digits, showsSeconds: showsSeconds)
      + ISODate.calendarAnnotation(showCalendar: showCalendar, calendar: calendar)
  }
}
