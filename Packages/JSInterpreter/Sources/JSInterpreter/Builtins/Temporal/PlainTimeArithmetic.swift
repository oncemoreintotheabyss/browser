import JSHeap

/// Temporal.PlainTime.prototype's add, subtract, until, and since.
extension JSRuntime {
  /// Temporal.PlainTime.prototype.add ( temporalDurationLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.add>
  static func plainTimeAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "add")
    let duration = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(runtime.makePlainTime(time.adding(duration)))
  }

  /// Temporal.PlainTime.prototype.subtract ( temporalDurationLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.subtract>
  static func plainTimeSubtract(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "subtract")
    let duration = try runtime.toTemporalDuration(runtime.argument(call, 0))
    return .object(runtime.makePlainTime(time.adding(duration.negated)))
  }

  /// Temporal.PlainTime.prototype.until ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.until>
  static func plainTimeUntil(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "until")
    return .object(try runtime.differencePlainTime(time, call, isSince: false))
  }

  /// Temporal.PlainTime.prototype.since ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.since>
  static func plainTimeSince(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "since")
    return .object(try runtime.differencePlainTime(time, call, isSince: true))
  }

  /// DifferenceTemporalPlainTime: the rounded time from this time to the
  /// other, in hours at most by default, negated for since.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalplaintime>
  mutating func differencePlainTime(_ time: TimeRecord, _ call: HostCall, isSince: Bool)
    throws(JSThrow) -> JSObject
  {
    let other = try toTemporalTime(argument(call, 0), options: .undefined)
    let options = try temporalOptions(argument(call, 1))
    let settings = try timeDifferenceSettings(options, isSince: isSince, defaultLargest: .hour)
    let increment = settings.increment * settings.smallestUnit.nanoseconds
    let difference = other.nanosecondsSinceMidnight - time.nanosecondsSinceMidnight
    let rounded = settings.mode.round(difference, toIncrement: increment)
    let result = DurationRecord().withTime(rounded, balancedFrom: settings.largestUnit)
    return try makeDuration(isSince ? result.negated : result)
  }
}

extension TimeRecord {
  /// AddDurationToTime: the duration's hours and smaller units added, the
  /// time wrapping around midnight; its days and larger units are ignored.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtotime>
  func adding(_ duration: DurationRecord) -> TimeRecord {
    TimeRecord(wrapping: nanosecondsSinceMidnight + duration.timeNanoseconds)
  }
}
