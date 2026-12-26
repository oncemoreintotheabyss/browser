import JSHeap

/// Temporal.ZonedDateTime.prototype.add and subtract.
extension JSRuntime {
  /// Temporal.ZonedDateTime.prototype.add ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.add>
  static func zonedDateTimeAdd(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "add")
    return .object(try runtime.addDuration(toZoned: zoned, call, isSubtraction: false))
  }

  /// Temporal.ZonedDateTime.prototype.subtract ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.subtract>
  static func zonedDateTimeSubtract(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "subtract")
    return .object(try runtime.addDuration(toZoned: zoned, call, isSubtraction: true))
  }

  /// AddDurationToZonedDateTime.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtozoneddatetime>
  private mutating func addDuration(
    toZoned zoned: ZonedDateTime, _ call: HostCall, isSubtraction: Bool
  )
    throws(JSThrow) -> JSObject
  {
    let input = try toTemporalDuration(argument(call, 0))
    let duration = isSubtraction ? input.negated : input
    let isConstrained = try overflowOption(temporalOptions(argument(call, 1)))
    var result = zoned
    result.epochNanoseconds = try addZoned(
      zoned, duration.internalDuration, isConstrained: isConstrained)
    return try makeZonedDateTime(result)
  }

  /// AddZonedDateTime: the date part added to the wall-clock date in the
  /// calendar, the wall-clock time kept, then the time part added as
  /// exact time.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-addzoneddatetime>
  mutating func addZoned(
    _ zoned: ZonedDateTime, _ duration: InternalDuration, isConstrained: Bool
  ) throws(JSThrow) -> Int128 {
    var start = zoned.epochNanoseconds
    if duration.date != DateDuration() {
      let dateTime = zoned.dateTime
      guard
        let date = dateTime.date.adding(
          duration.date, isConstrained: isConstrained, calendar: zoned.calendar)
      else { throw makeError(.rangeError, "The resulting date is out of range or invalid") }
      let intermediate = ISODateTime(date: date, time: dateTime.time)
      guard intermediate.isWithinLimits else {
        throw makeError(.rangeError, "The resulting date-time is out of range")
      }
      start = try epochNanoseconds(zoned.timeZone, intermediate, .compatible)
    }
    let result = start + duration.time
    guard EpochNanoseconds.isValid(result) else {
      throw makeError(.rangeError, "The resulting instant is out of range")
    }
    return result
  }
}

extension DurationRecord {
  /// ToInternalDurationRecord: the date fields as they are, days
  /// included, and the time fields as one time duration.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-tointernaldurationrecord>
  var internalDuration: InternalDuration {
    InternalDuration(date: calendarDuration, time: timeNanoseconds)
  }
}
