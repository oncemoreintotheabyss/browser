import JSHeap

/// Temporal.PlainYearMonth.prototype.until and since.
extension JSRuntime {
  /// Temporal.PlainYearMonth.prototype.until ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.until>
  static func plainYearMonthUntil(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "until")
    return .object(try runtime.differencePlainYearMonth(date, call, isSince: false))
  }

  /// Temporal.PlainYearMonth.prototype.since ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.since>
  static func plainYearMonthSince(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "since")
    return .object(try runtime.differencePlainYearMonth(date, call, isSince: true))
  }

  /// DifferenceTemporalPlainYearMonth: the years and months from the
  /// first of this month to the first of the other, in years at most by
  /// default, rounded relative to the first, and negated for since.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalplainyearmonth>
  private mutating func differencePlainYearMonth(
    _ yearMonth: ISODate, _ call: HostCall, isSince: Bool
  ) throws(JSThrow) -> JSObject {
    let otherYearMonth = try toTemporalYearMonth(argument(call, 0), options: .undefined)
    guard otherYearMonth.calendar == calendarID(of: call.this) else {
      throw makeError(.rangeError, "The months are in different calendars")
    }
    let other = otherYearMonth.date
    let options = try temporalOptions(argument(call, 1))
    let settings = try differenceSettings(
      options, isSince: isSince, units: .year ... .month, fallbackSmallest: .month,
      defaultLargest: .year)
    if yearMonth == other { return try makeDuration(DurationRecord()) }
    let calendar = otherYearMonth.calendar
    let start = try firstOfMonth(yearMonth, calendar: calendar)
    let end = try firstOfMonth(other, calendar: calendar)
    var difference = start.until(end, largestUnit: settings.largestUnit, calendar: calendar)
    difference.weeks = 0
    difference.days = 0
    var duration = InternalDuration(date: difference)
    if settings.smallestUnit != .month || settings.increment != 1 {
      let destination = Int128(end.epochDays) * TemporalUnit.day.nanoseconds
      var rounding = RelativeRounding(origin: start, destination: destination, settings: settings)
      rounding.calendar = calendar
      guard let rounded = rounding.round(duration) else {
        throw makeError(.rangeError, "The rounded duration is out of range")
      }
      duration = rounded
    }
    let result = duration.date.record.withTime(duration.time, balancedFrom: .day)
    return try makeDuration(isSince ? result.negated : result)
  }

  /// CalendarDateFromFields for the first of the month: a RangeError
  /// when that day is outside the limits.
  private mutating func firstOfMonth(_ yearMonth: ISODate, calendar: String) throws(JSThrow)
    -> ISODate
  {
    var fields = CalendarFields(yearMonthOf: yearMonth, calendar: calendar)
    fields.day = 1
    return try calendarDate(from: fields, calendar: calendar, isConstrained: true)
  }
}
