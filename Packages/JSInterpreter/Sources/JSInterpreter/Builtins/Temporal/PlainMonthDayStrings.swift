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
    return runtime.stringValue(date.monthDayString(showCalendar: showCalendar ?? "auto").utf16)
  }

  /// Temporal.PlainMonthDay.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.tojson>
  static func plainMonthDayToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "toJSON")
    return runtime.stringValue(date.monthDayString(showCalendar: "auto").utf16)
  }

  /// Temporal.PlainMonthDay.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), without ECMA-402: the same string as toJSON.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.tolocalestring>
  static func plainMonthDayToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "toLocaleString")
    return runtime.stringValue(date.monthDayString(showCalendar: "auto").utf16)
  }
}
