import JSHeap

/// Temporal.ZonedDateTime.prototype's methods that convert it or change
/// its time zone or calendar.
extension JSRuntime {
  mutating func installZonedDateTimeMethods(_ context: RealmContext, on prototype: JSObject) {
    defineMethod(prototype, "add", 1, context, Self.zonedDateTimeAdd)
    defineMethod(prototype, "equals", 1, context, Self.zonedDateTimeEquals)
    defineMethod(
      prototype, "getTimeZoneTransition", 1, context, Self.zonedDateTimeGetTimeZoneTransition)
    defineMethod(prototype, "round", 1, context, Self.zonedDateTimeRound)
    defineMethod(prototype, "since", 1, context, Self.zonedDateTimeSince)
    defineMethod(prototype, "startOfDay", 0, context, Self.zonedDateTimeStartOfDay)
    defineMethod(prototype, "subtract", 1, context, Self.zonedDateTimeSubtract)
    defineMethod(prototype, "toInstant", 0, context) { runtime, call throws(JSThrow) in
      let zoned = try runtime.thisZonedDateTime(call, "toInstant")
      return .object(try runtime.makeInstant(zoned.epochNanoseconds))
    }
    defineMethod(prototype, "toJSON", 0, context, Self.zonedDateTimeToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.zonedDateTimeToLocaleString)
    defineMethod(prototype, "toPlainDate", 0, context) { runtime, call throws(JSThrow) in
      let zoned = try runtime.thisZonedDateTime(call, "toPlainDate")
      return .object(try runtime.makePlainDate(zoned.dateTime.date, calendar: zoned.calendar))
    }
    defineMethod(prototype, "toPlainDateTime", 0, context) { runtime, call throws(JSThrow) in
      let zoned = try runtime.thisZonedDateTime(call, "toPlainDateTime")
      return .object(try runtime.makePlainDateTime(zoned.dateTime, calendar: zoned.calendar))
    }
    defineMethod(prototype, "toPlainTime", 0, context) { runtime, call throws(JSThrow) in
      let zoned = try runtime.thisZonedDateTime(call, "toPlainTime")
      return .object(runtime.makePlainTime(zoned.dateTime.time))
    }
    defineMethod(prototype, "toString", 0, context, Self.zonedDateTimeToString)
    defineMethod(prototype, "until", 1, context, Self.zonedDateTimeUntil)
    defineMethod(prototype, "with", 1, context, Self.zonedDateTimeWith)
    defineMethod(prototype, "withCalendar", 1, context, Self.zonedDateTimeWithCalendar)
    defineMethod(prototype, "withPlainTime", 0, context, Self.zonedDateTimeWithPlainTime)
    defineMethod(prototype, "withTimeZone", 1, context, Self.zonedDateTimeWithTimeZone)
  }

  /// Temporal.ZonedDateTime.prototype.startOfDay ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.startofday>
  static func zonedDateTimeStartOfDay(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "startOfDay")
    guard let start = zoned.timeZone.startOfDay(zoned.dateTime.date) else {
      throw runtime.makeError(.rangeError, "The start of the day is out of range")
    }
    zoned.epochNanoseconds = start
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.ZonedDateTime.prototype.withTimeZone ( timeZoneLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.withtimezone>
  static func zonedDateTimeWithTimeZone(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "withTimeZone")
    zoned.timeZone = try runtime.toTemporalTimeZone(runtime.argument(call, 0))
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.ZonedDateTime.prototype.withCalendar ( calendarLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.withcalendar>
  static func zonedDateTimeWithCalendar(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "withCalendar")
    zoned.calendar = try runtime.toTemporalCalendarIdentifier(runtime.argument(call, 0))
    return .object(try runtime.makeZonedDateTime(zoned))
  }
}
