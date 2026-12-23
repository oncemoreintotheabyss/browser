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
    return runtime.stringValue(date.yearMonthString(showCalendar: showCalendar ?? "auto").utf16)
  }

  /// Temporal.PlainYearMonth.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.tojson>
  static func plainYearMonthToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "toJSON")
    return runtime.stringValue(date.yearMonthString(showCalendar: "auto").utf16)
  }

  /// Temporal.PlainYearMonth.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), without ECMA-402: the same string as toJSON.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.tolocalestring>
  static func plainYearMonthToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "toLocaleString")
    return runtime.stringValue(date.yearMonthString(showCalendar: "auto").utf16)
  }
}

extension ISODate {
  /// TemporalYearMonthToString: the year and month, with the reference
  /// day when the calendar annotation is shown, then the annotation.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporalyearmonthtostring>
  func yearMonthString(showCalendar: String) -> String {
    var text = JSRuntime.padISOYear(Double(year)) + "-" + JSRuntime.pad(Double(month))
    if showCalendar == "always" || showCalendar == "critical" {
      text += "-" + JSRuntime.pad(Double(day))
    }
    return text + Self.calendarAnnotation(showCalendar: showCalendar)
  }

  /// TemporalMonthDayToString: the month and day, after the reference
  /// year when the calendar annotation is shown, then the annotation.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporalmonthdaytostring>
  func monthDayString(showCalendar: String) -> String {
    var text = JSRuntime.pad(Double(month)) + "-" + JSRuntime.pad(Double(day))
    if showCalendar == "always" || showCalendar == "critical" {
      text = JSRuntime.padISOYear(Double(year)) + "-" + text
    }
    return text + Self.calendarAnnotation(showCalendar: showCalendar)
  }
}
