import JSHeap

/// Temporal.ZonedDateTime.prototype's string conversions.
extension JSRuntime {
  /// What TemporalZonedDateTimeToString shows besides the date and time.
  struct ZonedStringOptions {
    var showCalendar = "auto"
    var showOffset = true
    var showTimeZone = "auto"
  }

  /// Temporal.ZonedDateTime.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.tostring>
  static func zonedDateTimeToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    var shown = ZonedStringOptions()
    shown.showCalendar =
      try runtime.temporalStringOption(
        options, "calendarName", allowed: ["auto", "always", "never", "critical"]) ?? "auto"
    let digits = try runtime.fractionalSecondDigits(options)
    shown.showOffset =
      try runtime.temporalStringOption(options, "offset", allowed: ["auto", "never"]) != "never"
    let mode = try runtime.roundingMode(options, fallback: .trunc)
    let smallestUnit = try runtime.unitOption(options, "smallestUnit")
    shown.showTimeZone =
      try runtime.temporalStringOption(
        options, "timeZoneName", allowed: ["auto", "never", "critical"]) ?? "auto"
    let showsSeconds = smallestUnit != .unit(.minute)
    let precision =
      showsSeconds
      ? try runtime.secondsPrecision(smallestUnit, digits: digits)
      : (digits: nil, increment: TemporalUnit.minute.nanoseconds)
    var rounded = zoned
    rounded.epochNanoseconds = mode.roundAsIfPositive(
      zoned.epochNanoseconds, toIncrement: precision.increment)
    guard EpochNanoseconds.isValid(rounded.epochNanoseconds) else {
      throw runtime.makeError(.rangeError, "The rounded instant is out of range")
    }
    let text = rounded.string(digits: precision.digits, showsSeconds: showsSeconds, shown)
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.ZonedDateTime.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.tojson>
  static func zonedDateTimeToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "toJSON")
    return runtime.stringValue(zoned.string(digits: nil, ZonedStringOptions()).utf16)
  }

  /// Temporal.ZonedDateTime.prototype.toLocaleString ( [ locales [ ,
  /// options ] ] ), without ECMA-402: the same string as toJSON.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.tolocalestring>
  static func zonedDateTimeToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "toLocaleString")
    return runtime.stringValue(zoned.string(digits: nil, ZonedStringOptions()).utf16)
  }
}

extension ZonedDateTime {
  /// TemporalZonedDateTimeToString, already rounded: the wall-clock date
  /// and time, the offset, the time zone annotation, and the calendar
  /// annotation, each as asked.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-temporalzoneddatetimetostring>
  func string(
    digits: Int?, showsSeconds: Bool = true, _ shown: JSRuntime.ZonedStringOptions
  ) -> String {
    var text = dateTime.string(digits: digits, showsSeconds: showsSeconds, showCalendar: "never")
    if shown.showOffset { text += TemporalTimeZone.formatOffset(offsetNanoseconds) }
    if shown.showTimeZone != "never" {
      text += "[" + (shown.showTimeZone == "critical" ? "!" : "") + timeZone.identifier + "]"
    }
    return text + ISODate.calendarAnnotation(showCalendar: shown.showCalendar)
  }
}
