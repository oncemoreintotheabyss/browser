import JSHeap

/// The other types' conversions to Temporal.ZonedDateTime.
extension JSRuntime {
  /// Temporal.Instant.prototype.toZonedDateTimeISO ( timeZone ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.tozoneddatetimeiso>
  static func instantToZonedDateTimeISO(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "toZonedDateTimeISO")
    let timeZone = try runtime.toTemporalTimeZone(runtime.argument(call, 0))
    let zoned = ZonedDateTime(epochNanoseconds: nanoseconds, timeZone: timeZone)
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.PlainDateTime.prototype.toZonedDateTime ( temporalTimeZoneLike
  /// [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.tozoneddatetime>
  static func plainDateTimeToZonedDateTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "toZonedDateTime")
    let timeZone = try runtime.toTemporalTimeZone(runtime.argument(call, 0))
    let options = try runtime.temporalOptions(runtime.argument(call, 1))
    let disambiguation = try runtime.disambiguationOption(options)
    let nanoseconds = try runtime.epochNanoseconds(timeZone, dateTime, disambiguation)
    let zoned = ZonedDateTime(
      epochNanoseconds: nanoseconds, timeZone: timeZone, calendar: runtime.calendarID(of: call.this)
    )
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.PlainDate.prototype.toZonedDateTime ( item ): the start of
  /// the day in a time zone, or the date at the `plainTime` given.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.tozoneddatetime>
  static func plainDateToZonedDateTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toZonedDateTime")
    let item = runtime.argument(call, 0)
    var timeZoneLike = item
    var plainTime = JSValue.undefined
    if let object = item.object {
      let value = try runtime.get(object, runtime.heap.propertyKey("timeZone"), receiver: item)
      if !value.isUndefined {
        timeZoneLike = value
        plainTime = try runtime.get(object, runtime.heap.propertyKey("plainTime"), receiver: item)
      }
    }
    let timeZone = try runtime.toTemporalTimeZone(timeZoneLike)
    let nanoseconds: Int128
    if plainTime.isUndefined {
      guard let start = timeZone.startOfDay(date) else {
        throw runtime.makeError(.rangeError, "The start of the day is out of range")
      }
      nanoseconds = start
    } else {
      let time = try runtime.toTemporalTime(plainTime, options: .undefined)
      let dateTime = ISODateTime(date: date, time: time)
      guard dateTime.isWithinLimits else {
        throw runtime.makeError(.rangeError, "The date-time is out of range")
      }
      nanoseconds = try runtime.epochNanoseconds(timeZone, dateTime, .compatible)
    }
    let zoned = ZonedDateTime(
      epochNanoseconds: nanoseconds, timeZone: timeZone, calendar: runtime.calendarID(of: call.this)
    )
    return .object(try runtime.makeZonedDateTime(zoned))
  }
}
