import JSHeap

/// Temporal.Duration.prototype.add and subtract, for durations whose days
/// are 24 hours.
extension JSRuntime {
  /// Temporal.Duration.prototype.add ( other ).
  ///
  /// Temporal section 7.3.18: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.add>
  static func durationAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let record = try runtime.thisDuration(call, "add")
    let other = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(try runtime.makeDuration(try runtime.addDurations(record, other)))
  }

  /// Temporal.Duration.prototype.subtract ( other ).
  ///
  /// Temporal section 7.3.19: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.subtract>
  static func durationSubtract(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDuration(call, "subtract")
    let other = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(try runtime.makeDuration(try runtime.addDurations(record, other.negated)))
  }

  /// AddDurations: the sum balanced up to the larger of the two largest
  /// units; a RangeError when either has years, months, or weeks.
  ///
  /// Temporal section 7.5.44: <https://tc39.es/proposal-temporal/#sec-temporal-adddurations>
  mutating func addDurations(_ one: DurationRecord, _ two: DurationRecord) throws(JSThrow)
    -> DurationRecord
  {
    let largestUnit = min(one.defaultLargestUnit, two.defaultLargestUnit)
    if largestUnit < .day {
      throw makeError(.rangeError, "Adding years, months, or weeks needs a relativeTo date")
    }
    // Both are valid durations, so both have a day-and-time total.
    let sum = (one.dayAndTimeNanoseconds ?? 0) + (two.dayAndTimeNanoseconds ?? 0)
    guard sum.magnitude < DurationRecord.maximumTimeDuration.magnitude else {
      throw makeError(.rangeError, "The sum of the durations is out of range")
    }
    return DurationRecord().withTime(sum, balancedFrom: largestUnit)
  }
}
