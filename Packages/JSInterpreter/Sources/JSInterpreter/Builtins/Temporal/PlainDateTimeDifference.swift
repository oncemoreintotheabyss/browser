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
    let other = try toTemporalDateTime(argument(call, 0), options: .undefined)
    let options = try temporalOptions(argument(call, 1))
    let settings = try differenceSettings(
      options, isSince: isSince, units: .year ... .nanosecond, fallbackSmallest: .nanosecond,
      defaultLargest: .day)
    if dateTime == other { return try makeDuration(DurationRecord()) }
    var duration = dateTime.until(other, largestUnit: settings.largestUnit)
    if settings.smallestUnit != .nanosecond || settings.increment != 1 {
      let rounding = RelativeRounding(
        origin: dateTime.date, originTime: dateTime.time.nanosecondsSinceMidnight,
        destination: other.epochNanoseconds, settings: settings)
      guard let rounded = rounding.round(duration) else {
        throw makeError(.rangeError, "The rounded duration is out of range")
      }
      duration = rounded
    }
    let result = duration.date.record.withTime(duration.time, balancedFrom: settings.largestUnit)
    return try makeDuration(isSince ? result.negated : result)
  }
}
