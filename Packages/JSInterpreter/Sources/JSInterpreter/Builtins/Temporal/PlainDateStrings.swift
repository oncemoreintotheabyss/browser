import JSHeap

/// Temporal.PlainDate.prototype's string conversions.
extension JSRuntime {
  /// Temporal.PlainDate.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.tostring>
  static func plainDateToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let showCalendar = try runtime.temporalStringOption(
      options, "calendarName", allowed: ["auto", "always", "never", "critical"])
    let calendar = runtime.calendarID(of: call.this)
    return runtime.stringValue(
      date.string(showCalendar: showCalendar ?? "auto", calendar: calendar).utf16)
  }

  /// Temporal.PlainDate.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.tojson>
  static func plainDateToJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toJSON")
    let calendar = runtime.calendarID(of: call.this)
    return runtime.stringValue(date.string(showCalendar: "auto", calendar: calendar).utf16)
  }

  /// Temporal.PlainDate.prototype.toLocaleString ( [ locales [ , options ]
  /// ] ), through Intl.DateTimeFormat.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.tolocalestring>
  static func plainDateToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    _ = try runtime.thisPlainDate(call, "toLocaleString")
    return try runtime.temporalLocaleString(call.this, call, required: .date, defaults: .date)
  }
}

extension ISODate {
  /// TemporalDateToString: the date, then the calendar annotation that
  /// `showCalendar` asks for.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporaldatetostring>
  func string(showCalendar: String, calendar: String = "iso8601") -> String {
    let text =
      JSRuntime.padISOYear(Double(year)) + "-" + JSRuntime.pad(Double(month)) + "-"
      + JSRuntime.pad(Double(day))
    return text + Self.calendarAnnotation(showCalendar: showCalendar, calendar: calendar)
  }

  /// FormatCalendarAnnotation: the calendar, unless `showCalendar` is
  /// "never", or "auto" and the calendar is ISO 8601's.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-formatcalendarannotation>
  static func calendarAnnotation(showCalendar: String, calendar: String = "iso8601") -> String {
    switch showCalendar {
    case "never": ""
    case "auto" where calendar == "iso8601": ""
    case "critical": "[!u-ca=\(calendar)]"
    default: "[u-ca=\(calendar)]"
    }
  }
}
