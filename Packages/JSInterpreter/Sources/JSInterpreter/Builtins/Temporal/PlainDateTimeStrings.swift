import JSHeap

/// Temporal.PlainDateTime.prototype's string conversions, and its
/// conversions to the other plain types.
extension JSRuntime {
  /// Temporal.PlainDateTime.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.tostring>
  static func plainDateTimeToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let showCalendar = try runtime.temporalStringOption(
      options, "calendarName", allowed: ["auto", "always", "never", "critical"])
    let digits = try runtime.fractionalSecondDigits(options)
    let mode = try runtime.roundingMode(options, fallback: .trunc)
    let smallestUnit = try runtime.unitOption(options, "smallestUnit")
    let showsSeconds = smallestUnit != .unit(.minute)
    let precision =
      showsSeconds
      ? try runtime.secondsPrecision(smallestUnit, digits: digits)
      : (digits: nil, increment: TemporalUnit.minute.nanoseconds)
    let rounded = dateTime.rounded(toIncrement: precision.increment, mode: mode)
    guard rounded.isWithinLimits else {
      throw runtime.makeError(.rangeError, "The rounded date-time is out of range")
    }
    let text = rounded.string(
      digits: precision.digits, showsSeconds: showsSeconds, showCalendar: showCalendar ?? "auto",
      calendar: runtime.calendarID(of: call.this))
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.PlainDateTime.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.tojson>
  static func plainDateTimeToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "toJSON")
    let text = dateTime.string(digits: nil, calendar: runtime.calendarID(of: call.this))
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.PlainDateTime.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), through Intl.DateTimeFormat.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.tolocalestring>
  static func plainDateTimeToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    _ = try runtime.thisPlainDateTime(call, "toLocaleString")
    return try runtime.temporalLocaleString(call.this, call, required: .any, defaults: .all)
  }

  /// Temporal.PlainDateTime.prototype.toPlainDate ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.toplaindate>
  static func plainDateTimeToPlainDate(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "toPlainDate")
    let calendar = runtime.calendarID(of: call.this)
    return .object(try runtime.makePlainDate(dateTime.date, calendar: calendar))
  }

  /// Temporal.PlainDateTime.prototype.toPlainTime ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.toplaintime>
  static func plainDateTimeToPlainTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "toPlainTime")
    return .object(runtime.makePlainTime(dateTime.time))
  }

  /// Temporal.PlainDate.prototype.toPlainDateTime ( [ temporalTime ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.toplaindatetime>
  static func plainDateToPlainDateTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toPlainDateTime")
    let time = try runtime.timeOrMidnight(runtime.argument(call, 0))
    let calendar = runtime.calendarID(of: call.this)
    return .object(
      try runtime.makePlainDateTime(ISODateTime(date: date, time: time), calendar: calendar))
  }

  /// ToTimeRecordOrMidnight.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totimerecordormidnight>
  mutating func timeOrMidnight(_ item: JSValue) throws(JSThrow) -> TimeRecord {
    item.isUndefined ? TimeRecord() : try toTemporalTime(item, options: .undefined)
  }
}
