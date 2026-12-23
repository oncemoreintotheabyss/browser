import JSHeap

/// Temporal.PlainDate.prototype.until and since.
extension JSRuntime {
  /// Temporal.PlainDate.prototype.until ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.until>
  static func plainDateUntil(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "until")
    return .object(try runtime.differencePlainDate(date, call, isSince: false))
  }

  /// Temporal.PlainDate.prototype.since ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.since>
  static func plainDateSince(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "since")
    return .object(try runtime.differencePlainDate(date, call, isSince: true))
  }

  /// DifferenceTemporalPlainDate: the calendar's difference from this
  /// date to the other, in days at most by default, rounded relative to
  /// this date, and negated for since.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalplaindate>
  private mutating func differencePlainDate(_ date: ISODate, _ call: HostCall, isSince: Bool)
    throws(JSThrow) -> JSObject
  {
    let other = try toTemporalDate(argument(call, 0), options: .undefined)
    let options = try temporalOptions(argument(call, 1))
    let settings = try differenceSettings(
      options, isSince: isSince, units: .year ... .day, fallbackSmallest: .day,
      defaultLargest: .day)
    if date == other { return try makeDuration(DurationRecord()) }
    var duration = InternalDuration(date: date.until(other, largestUnit: settings.largestUnit))
    if settings.smallestUnit != .day || settings.increment != 1 {
      let destination = Int128(other.epochDays) * TemporalUnit.day.nanoseconds
      let rounding = RelativeRounding(origin: date, destination: destination, settings: settings)
      guard let rounded = rounding.round(duration) else {
        throw makeError(.rangeError, "The rounded duration is out of range")
      }
      duration = rounded
    }
    let result = duration.date.record.withTime(duration.time, balancedFrom: .day)
    return try makeDuration(isSince ? result.negated : result)
  }
}
