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
    return runtime.stringValue(date.string(showCalendar: showCalendar ?? "auto").utf16)
  }

  /// Temporal.PlainDate.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.tojson>
  static func plainDateToJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toJSON")
    return runtime.stringValue(date.string(showCalendar: "auto").utf16)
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
  func string(showCalendar: String) -> String {
    let text =
      JSRuntime.padISOYear(Double(year)) + "-" + JSRuntime.pad(Double(month)) + "-"
      + JSRuntime.pad(Double(day))
    return text + Self.calendarAnnotation(showCalendar: showCalendar)
  }

  /// FormatCalendarAnnotation for the ISO 8601 calendar.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-formatcalendarannotation>
  static func calendarAnnotation(showCalendar: String) -> String {
    switch showCalendar {
    case "always": "[u-ca=iso8601]"
    case "critical": "[!u-ca=iso8601]"
    default: ""
    }
  }
}
