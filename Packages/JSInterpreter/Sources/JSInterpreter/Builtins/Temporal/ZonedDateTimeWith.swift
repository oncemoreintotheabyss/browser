import JSHeap

/// Temporal.ZonedDateTime.prototype's with, withPlainTime, and
/// getTimeZoneTransition.
extension JSRuntime {
  /// Temporal.ZonedDateTime.prototype.with ( temporalZonedDateTimeLike [ ,
  /// options ] ): the fields given replace the wall-clock ones, and the
  /// offset, kept or given, is preferred when it still fits the zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.with>
  static func zonedDateTimeWith(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item), let object = item.object else {
      throw runtime.makeError(.typeError, "with needs an object of date and time fields")
    }
    let dateTime = zoned.dateTime
    var fields = CalendarFields(dateTime.date, calendar: zoned.calendar, time: dateTime.time)
    fields.offset = TemporalTimeZone.formatOffsetExactly(zoned.offsetNanoseconds)
    let partial = try runtime.calendarFields(
      object, calendar: zoned.calendar, includesTime: true, zoneNames: ["offset"],
      isPartial: true)
    fields = fields.merging(partial, calendar: zoned.calendar)
    let options = try runtime.temporalOptions(runtime.argument(call, 1))
    var resolution = OffsetResolution(behaviour: .wall)
    resolution.disambiguation = try runtime.disambiguationOption(options)
    resolution.offsetOption = try runtime.offsetOption(options, fallback: .prefer)
    let isConstrained = try runtime.overflowOption(options)
    let result = try runtime.isoDateTime(
      from: fields, calendar: zoned.calendar, isConstrained: isConstrained)
    var scanner = ISOStringScanner(fields.offset ?? "")
    let offset = scanner?.utcOffset(subMinutePrecision: true)?.nanoseconds ?? 0
    resolution.behaviour = .option(offset)
    zoned.epochNanoseconds = try runtime.interpretISODateTimeOffset(
      result.date, result.time, in: zoned.timeZone, resolution)
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.ZonedDateTime.prototype.withPlainTime ( [ plainTimeLike ] ):
  /// the same day at another time, or at its start.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.withplaintime>
  static func zonedDateTimeWithPlainTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "withPlainTime")
    let date = zoned.dateTime.date
    let plainTimeLike = runtime.argument(call, 0)
    if plainTimeLike.isUndefined {
      guard let start = zoned.timeZone.startOfDay(date) else {
        throw runtime.makeError(.rangeError, "The start of the day is out of range")
      }
      zoned.epochNanoseconds = start
    } else {
      let time = try runtime.toTemporalTime(plainTimeLike, options: .undefined)
      zoned.epochNanoseconds = try runtime.epochNanoseconds(
        zoned.timeZone, ISODateTime(date: date, time: time), .compatible)
    }
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.ZonedDateTime.prototype.getTimeZoneTransition (
  /// directionParam ): the zone's next or previous offset change, or
  /// null. UTC and offset zones have none; a named zone's transitions are
  /// not supported yet.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.gettimezonetransition>
  static func zonedDateTimeGetTimeZoneTransition(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "getTimeZoneTransition")
    let parameter = runtime.argument(call, 0)
    if parameter.isUndefined {
      throw runtime.makeError(.typeError, "getTimeZoneTransition needs a direction")
    }
    let options = try runtime.unitOptions(parameter, shorthand: "direction")
    let direction = try runtime.temporalStringOption(
      options, "direction", allowed: ["next", "previous"])
    guard let direction else {
      throw runtime.makeError(.rangeError, "direction is required")
    }
    let transition =
      direction == "next"
      ? zoned.timeZone.nextTransition(after: zoned.epochNanoseconds)
      : zoned.timeZone.previousTransition(before: zoned.epochNanoseconds)
    guard let transition else { return .null }
    var result = zoned
    result.epochNanoseconds = transition
    return .object(try runtime.makeZonedDateTime(result))
  }
}

extension TemporalTimeZone {
  /// FormatUTCOffsetNanoseconds: "+01:00", with seconds and a fraction
  /// only when they are not zero.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-formatutcoffsetnanoseconds>
  static func formatOffsetExactly(_ nanoseconds: Int128) -> String {
    let magnitude = nanoseconds.magnitude
    let second = TemporalUnit.second.nanoseconds.magnitude
    let seconds = magnitude / second
    let fraction = Int128(magnitude % second)
    var text = (nanoseconds < 0 ? "-" : "+") + JSRuntime.pad(Double(seconds / 3_600)) + ":"
    text += JSRuntime.pad(Double(seconds / 60 % 60))
    if seconds % 60 != 0 || fraction != 0 {
      text += ":" + JSRuntime.pad(Double(seconds % 60))
      text += DurationRecord.fractionalSeconds(fraction, digits: nil)
    }
    return text
  }
}
