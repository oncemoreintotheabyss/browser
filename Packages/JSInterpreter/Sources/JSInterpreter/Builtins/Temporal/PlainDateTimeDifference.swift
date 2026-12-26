import JSHeap

/// Temporal.PlainDateTime.prototype.until and since.
extension JSRuntime {
  /// Temporal.PlainDateTime.prototype.until ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.until>
  static func plainDateTimeUntil(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "until")
    return .object(try runtime.differencePlainDateTime(dateTime, call, isSince: false))
  }

  /// Temporal.PlainDateTime.prototype.since ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.since>
  static func plainDateTimeSince(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "since")
    return .object(try runtime.differencePlainDateTime(dateTime, call, isSince: true))
  }

  /// DifferenceTemporalPlainDateTime: the difference from this date-time
  /// to the other, in days at most by default, rounded relative to this
  /// date-time, and negated for since.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalplaindatetime>
  private mutating func differencePlainDateTime(
    _ dateTime: ISODateTime, _ call: HostCall, isSince: Bool
  ) throws(JSThrow) -> JSObject {
    let otherDateTime = try toTemporalDateTime(argument(call, 0), options: .undefined)
    guard otherDateTime.calendar == calendarID(of: call.this) else {
      throw makeError(.rangeError, "The date-times are in different calendars")
    }
    let other = otherDateTime.dateTime
    let options = try temporalOptions(argument(call, 1))
    let settings = try differenceSettings(
      options, isSince: isSince, units: .year ... .nanosecond, fallbackSmallest: .nanosecond,
      defaultLargest: .day)
    let duration = try differenceWithRounding(
      from: dateTime, to: other, settings: settings, calendar: otherDateTime.calendar)
    let result = duration.date.record.withTime(duration.time, balancedFrom: settings.largestUnit)
    return try makeDuration(isSince ? result.negated : result)
  }

  /// DifferencePlainDateTimeWithRounding: the calendar's difference
  /// between two date-times, rounded relative to the first.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differenceplaindatetimewithrounding>
  mutating func differenceWithRounding(
    from origin: ISODateTime, to destination: ISODateTime, settings: DifferenceSettings,
    calendar: String = "iso8601"
  ) throws(JSThrow) -> InternalDuration {
    if origin == destination { return InternalDuration() }
    guard origin.isWithinLimits, destination.isWithinLimits else {
      throw makeError(.rangeError, "The date-time is out of range")
    }
    let duration = origin.until(
      destination, largestUnit: settings.largestUnit, calendar: calendar)
    if settings.smallestUnit == .nanosecond, settings.increment == 1 { return duration }
    var rounding = RelativeRounding(
      origin: origin.date, originTime: origin.time.nanosecondsSinceMidnight,
      destination: destination.epochNanoseconds, settings: settings)
    rounding.calendar = calendar
    guard let rounded = rounding.round(duration) else {
      throw makeError(.rangeError, "The rounded duration is out of range")
    }
    return rounded
  }

  /// DifferencePlainDateTimeWithTotal: the calendar's difference between
  /// two date-times as a fractional number of `unit`.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differenceplaindatetimewithtotal>
  mutating func differenceTotal(
    from origin: ISODateTime, to destination: ISODateTime, unit: TemporalUnit,
    calendar: String = "iso8601"
  ) throws(JSThrow) -> Double {
    if origin == destination { return 0 }
    guard origin.isWithinLimits, destination.isWithinLimits else {
      throw makeError(.rangeError, "The date-time is out of range")
    }
    let duration = origin.until(destination, largestUnit: unit, calendar: calendar)
    let settings = DifferenceSettings(
      largestUnit: unit, smallestUnit: unit, increment: 1, mode: .trunc)
    var rounding = RelativeRounding(
      origin: origin.date, originTime: origin.time.nanosecondsSinceMidnight,
      destination: destination.epochNanoseconds, settings: settings)
    rounding.calendar = calendar
    guard let total = rounding.total(duration) else {
      throw makeError(.rangeError, "The duration is out of range")
    }
    return total
  }
}
