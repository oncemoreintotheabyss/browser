import JSHeap

/// Temporal.Now's plain date, time, and date-time, and its zoned
/// date-time: the current date and time of day in a time zone.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-now-object>
extension JSRuntime {
  mutating func installNowPlainBuiltins(_ context: RealmContext, on now: JSObject) {
    defineMethod(now, "plainDateISO", 0, context) { runtime, call throws(JSThrow) in
      let dateTime = try runtime.systemDateTime(runtime.argument(call, 0))
      return .object(try runtime.makePlainDate(dateTime.date))
    }
    defineMethod(now, "plainDateTimeISO", 0, context) { runtime, call throws(JSThrow) in
      let dateTime = try runtime.systemDateTime(runtime.argument(call, 0))
      return .object(try runtime.makePlainDateTime(dateTime))
    }
    defineMethod(now, "plainTimeISO", 0, context) { runtime, call throws(JSThrow) in
      let dateTime = try runtime.systemDateTime(runtime.argument(call, 0))
      return .object(runtime.makePlainTime(dateTime.time))
    }
    defineMethod(now, "zonedDateTimeISO", 0, context) { runtime, call throws(JSThrow) in
      let timeZoneLike = runtime.argument(call, 0)
      let timeZone =
        timeZoneLike.isUndefined
        ? runtime.systemTimeZone : try runtime.toTemporalTimeZone(timeZoneLike)
      let zoned = ZonedDateTime(
        epochNanoseconds: Self.systemEpochNanoseconds(), timeZone: timeZone)
      return .object(try runtime.makeZonedDateTime(zoned))
    }
  }

  /// SystemDateTime ( temporalTimeZoneLike ): the date and time of day
  /// now in the time zone given, or in the system's.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-systemdatetime>
  mutating func systemDateTime(_ timeZoneLike: JSValue) throws(JSThrow) -> ISODateTime {
    let timeZone =
      timeZoneLike.isUndefined ? systemTimeZone : try toTemporalTimeZone(timeZoneLike)
    return timeZone.dateTime(at: Self.systemEpochNanoseconds())
  }

  /// SystemTimeZoneIdentifier: the runtime's time zone, or UTC when
  /// Temporal has no such zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-systemtimezoneidentifier>
  var systemTimeZone: TemporalTimeZone {
    TemporalTimeZone(identifier: timeZone.identifier) ?? .named("UTC")
  }
}
