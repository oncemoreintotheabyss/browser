import JSHeap

/// Temporal.Instant.prototype.until and since.
extension JSRuntime {
  /// Temporal.Instant.prototype.until ( other [ , options ] ).
  ///
  /// Temporal section 8.3.7: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.until>
  static func instantUntil(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "until")
    return .object(try runtime.differenceInstant(nanoseconds, call, isSince: false))
  }

  /// Temporal.Instant.prototype.since ( other [ , options ] ).
  ///
  /// Temporal section 8.3.8: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.since>
  static func instantSince(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "since")
    return .object(try runtime.differenceInstant(nanoseconds, call, isSince: true))
  }

  /// DifferenceTemporalInstant: the rounded time from this Instant to
  /// the other, negated for since.
  ///
  /// Temporal section 8.5.8: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalinstant>
  mutating func differenceInstant(_ nanoseconds: Int128, _ call: HostCall, isSince: Bool)
    throws(JSThrow) -> JSObject
  {
    let other = try toTemporalInstant(argument(call, 0))
    let options = try temporalOptions(argument(call, 1))
    let settings = try timeDifferenceSettings(options, isSince: isSince, defaultLargest: .second)
    let increment = settings.increment * settings.smallestUnit.nanoseconds
    let time = settings.mode.round(other - nanoseconds, toIncrement: increment)
    let result = DurationRecord().withTime(time, balancedFrom: settings.largestUnit)
    return try makeDuration(isSince ? result.negated : result)
  }
}
