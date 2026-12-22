import JSHeap

/// Temporal.Instant.prototype.add and subtract.
extension JSRuntime {
  /// Temporal.Instant.prototype.add ( temporalDurationLike ).
  ///
  /// Temporal section 8.3.5: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.add>
  static func instantAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "add")
    let duration = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(try runtime.addDuration(duration, to: nanoseconds))
  }

  /// Temporal.Instant.prototype.subtract ( temporalDurationLike ).
  ///
  /// Temporal section 8.3.6: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.subtract>
  static func instantSubtract(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "subtract")
    let duration = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(try runtime.addDuration(duration.negated, to: nanoseconds))
  }

  /// AddDurationToInstant: only hours and smaller units, since an
  /// Instant has no calendar or time zone.
  ///
  /// Temporal section 8.5.10: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtoinstant>
  mutating func addDuration(_ duration: DurationRecord, to nanoseconds: Int128)
    throws(JSThrow) -> JSObject
  {
    if duration.defaultLargestUnit.isDateUnit {
      throw makeError(.rangeError, "An Instant can only add hours and smaller units")
    }
    return try makeInstant(nanoseconds + duration.timeNanoseconds)
  }
}
