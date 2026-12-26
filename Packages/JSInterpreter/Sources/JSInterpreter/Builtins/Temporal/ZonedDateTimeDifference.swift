import JSHeap

/// Temporal.ZonedDateTime.prototype.until and since.
extension JSRuntime {
  /// Temporal.ZonedDateTime.prototype.until ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.until>
  static func zonedDateTimeUntil(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "until")
    return .object(try runtime.differenceZoned(zoned, call, isSince: false))
  }

  /// Temporal.ZonedDateTime.prototype.since ( other [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.since>
  static func zonedDateTimeSince(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "since")
    return .object(try runtime.differenceZoned(zoned, call, isSince: true))
  }

  /// DifferenceTemporalZonedDateTime: in hours at most by default, as
  /// exact time; with a date unit, by the calendar in the time zone,
  /// which both must share.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencetemporalzoneddatetime>
  private mutating func differenceZoned(_ zoned: ZonedDateTime, _ call: HostCall, isSince: Bool)
    throws(JSThrow) -> JSObject
  {
    let other = try toTemporalZonedDateTime(argument(call, 0), options: .undefined)
    guard other.calendar == zoned.calendar else {
      throw makeError(.rangeError, "The ZonedDateTimes are in different calendars")
    }
    let options = try temporalOptions(argument(call, 1))
    let settings = try differenceSettings(
      options, isSince: isSince, units: .year ... .nanosecond, fallbackSmallest: .nanosecond,
      defaultLargest: .hour)
    if settings.largestUnit.isDateUnit {
      guard zoned.timeZone == other.timeZone else {
        throw makeError(.rangeError, "Both ZonedDateTimes must have the same time zone")
      }
      if zoned.epochNanoseconds == other.epochNanoseconds {
        return try makeDuration(DurationRecord())
      }
    }
    let duration = try differenceZonedWithRounding(
      zoned, to: other.epochNanoseconds, settings: settings)
    let result = duration.date.record.withTime(
      duration.time, balancedFrom: max(settings.largestUnit, .hour))
    return try makeDuration(isSince ? result.negated : result)
  }

  /// DifferenceZonedDateTimeWithRounding: the exact time rounded, with a
  /// time unit as the largest; otherwise the difference in the time zone,
  /// rounded relative to the start.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencezoneddatetimewithrounding>
  mutating func differenceZonedWithRounding(
    _ zoned: ZonedDateTime, to destination: Int128, settings: DifferenceSettings
  ) throws(JSThrow) -> InternalDuration {
    if !settings.largestUnit.isDateUnit {
      let increment = settings.increment * settings.smallestUnit.nanoseconds
      let time = settings.mode.round(destination - zoned.epochNanoseconds, toIncrement: increment)
      return InternalDuration(time: time)
    }
    let duration = try differenceZoned(zoned, to: destination, largestUnit: settings.largestUnit)
    if settings.smallestUnit == .nanosecond, settings.increment == 1 { return duration }
    let start = zoned.dateTime
    let rounding = RelativeRounding(
      origin: start.date, originTime: start.time.nanosecondsSinceMidnight,
      destination: destination, settings: settings, timeZone: zoned.timeZone,
      calendar: zoned.calendar, originEpochNanoseconds: zoned.epochNanoseconds)
    guard let rounded = rounding.round(duration) else {
      throw makeError(.rangeError, "The rounded duration is out of range")
    }
    return rounded
  }

  /// DifferenceZonedDateTimeWithTotal: the difference as a fractional
  /// number of `unit`, by exact time for a time unit.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencezoneddatetimewithtotal>
  mutating func differenceZonedTotal(
    _ zoned: ZonedDateTime, to destination: Int128, unit: TemporalUnit
  ) throws(JSThrow) -> Double {
    guard unit.isDateUnit else {
      return Self.quotient(destination - zoned.epochNanoseconds, unit.nanoseconds)
    }
    let duration = try differenceZoned(zoned, to: destination, largestUnit: unit)
    let start = zoned.dateTime
    let settings = DifferenceSettings(
      largestUnit: unit, smallestUnit: unit, increment: 1, mode: .trunc)
    let rounding = RelativeRounding(
      origin: start.date, originTime: start.time.nanosecondsSinceMidnight,
      destination: destination, settings: settings, timeZone: zoned.timeZone,
      calendar: zoned.calendar, originEpochNanoseconds: zoned.epochNanoseconds)
    guard let total = rounding.total(duration) else {
      throw makeError(.rangeError, "The duration is out of range")
    }
    return total
  }

  /// DifferenceZonedDateTime: the calendar's difference between the
  /// wall-clock dates, a day or two short when the times of day would
  /// make the rest change sign, and the exact time remaining.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-differencezoneddatetime>
  mutating func differenceZoned(
    _ zoned: ZonedDateTime, to destination: Int128, largestUnit: TemporalUnit
  ) throws(JSThrow) -> InternalDuration {
    let total = destination - zoned.epochNanoseconds
    if total == 0 { return InternalDuration() }
    let start = zoned.dateTime
    let end = zoned.timeZone.dateTime(at: destination)
    if start.date == end.date { return InternalDuration(time: total) }
    let sign = total < 0 ? -1 : 1
    let maximumCorrection = sign == 1 ? 2 : 1
    let timeOfDay = end.time.nanosecondsSinceMidnight - start.time.nanosecondsSinceMidnight
    var correction = timeOfDay.signum() == Int128(-sign) ? 1 : 0
    while correction <= maximumCorrection {
      let date = ISODate(epochDays: end.date.epochDays - correction * sign)
      let intermediate = ISODateTime(date: date, time: start.time)
      let intermediateNanoseconds = try epochNanoseconds(zoned.timeZone, intermediate, .compatible)
      let time = destination - intermediateNanoseconds
      if time.signum() != Int128(-sign) {
        let dateDifference = start.date.until(
          date, largestUnit: min(largestUnit, .day), calendar: zoned.calendar)
        return InternalDuration(date: dateDifference, time: time)
      }
      correction += 1
    }
    throw makeError(.rangeError, "The time zone's offsets make the difference undefined")
  }
}
