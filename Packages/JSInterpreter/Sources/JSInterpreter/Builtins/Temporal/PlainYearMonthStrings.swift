import JSHeap

/// Temporal.PlainYearMonth.prototype's string conversions.
extension JSRuntime {
  /// Temporal.PlainYearMonth.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.tostring>
  static func plainYearMonthToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let showCalendar = try runtime.temporalStringOption(
      options, "calendarName", allowed: ["auto", "always", "never", "critical"])
    let calendar = runtime.calendarID(of: call.this)
    let text = date.yearMonthString(showCalendar: showCalendar ?? "auto", calendar: calendar)
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.PlainYearMonth.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.tojson>
  static func plainYearMonthToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "toJSON")
    let calendar = runtime.calendarID(of: call.this)
    return runtime.stringValue(date.yearMonthString(showCalendar: "auto", calendar: calendar).utf16)
  }

  /// Temporal.PlainYearMonth.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), through Intl.DateTimeFormat.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.tolocalestring>
  static func plainYearMonthToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    _ = try runtime.thisPlainYearMonth(call, "toLocaleString")
    return try runtime.temporalLocaleString(call.this, call, required: .date, defaults: .date)
  }
}

extension ISODate {
  /// TemporalYearMonthToString: the year and month, with the reference
  /// day when the calendar annotation is shown or the calendar is not ISO
  /// 8601's, then the annotation.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporalyearmonthtostring>
  func yearMonthString(showCalendar: String, calendar: String = "iso8601") -> String {
    var text = JSRuntime.padISOYear(Double(year)) + "-" + JSRuntime.pad(Double(month))
    if showCalendar == "always" || showCalendar == "critical" || calendar != "iso8601" {
      text += "-" + JSRuntime.pad(Double(day))
    }
    return text + Self.calendarAnnotation(showCalendar: showCalendar, calendar: calendar)
  }

  /// TemporalMonthDayToString: the month and day, after the reference
  /// year when the calendar annotation is shown or the calendar is not
  /// ISO 8601's, then the annotation.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporalmonthdaytostring>
  func monthDayString(showCalendar: String, calendar: String = "iso8601") -> String {
    var text = JSRuntime.pad(Double(month)) + "-" + JSRuntime.pad(Double(day))
    if showCalendar == "always" || showCalendar == "critical" || calendar != "iso8601" {
      text = JSRuntime.padISOYear(Double(year)) + "-" + text
    }
    return text + Self.calendarAnnotation(showCalendar: showCalendar, calendar: calendar)
  }
}
