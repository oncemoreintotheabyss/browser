import JSHeap

/// Temporal.PlainMonthDay.prototype's string conversions.
extension JSRuntime {
  /// Temporal.PlainMonthDay.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.tostring>
  static func plainMonthDayToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let showCalendar = try runtime.temporalStringOption(
      options, "calendarName", allowed: ["auto", "always", "never", "critical"])
    let calendar = runtime.calendarID(of: call.this)
    let text = date.monthDayString(showCalendar: showCalendar ?? "auto", calendar: calendar)
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.PlainMonthDay.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.tojson>
  static func plainMonthDayToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "toJSON")
    let calendar = runtime.calendarID(of: call.this)
    return runtime.stringValue(date.monthDayString(showCalendar: "auto", calendar: calendar).utf16)
  }

  /// Temporal.PlainMonthDay.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), through Intl.DateTimeFormat.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.tolocalestring>
  static func plainMonthDayToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    _ = try runtime.thisPlainMonthDay(call, "toLocaleString")
    return try runtime.temporalLocaleString(call.this, call, required: .date, defaults: .date)
  }
}
