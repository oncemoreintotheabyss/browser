import JSHeap

/// Temporal.PlainTime.prototype's string conversions.
extension JSRuntime {
  /// Temporal.PlainTime.prototype.toString ( [ options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.tostring>
  static func plainTimeToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let digits = try runtime.fractionalSecondDigits(options)
    let mode = try runtime.roundingMode(options, fallback: .trunc)
    let smallestUnit = try runtime.unitOption(options, "smallestUnit")
    let showsSeconds = smallestUnit != .unit(.minute)
    let precision =
      showsSeconds
      ? try runtime.secondsPrecision(smallestUnit, digits: digits)
      : (digits: nil, increment: TemporalUnit.minute.nanoseconds)
    let rounded = TimeRecord(
      wrapping: mode.round(time.nanosecondsSinceMidnight, toIncrement: precision.increment))
    let text = rounded.string(digits: precision.digits, showsSeconds: showsSeconds)
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.PlainTime.prototype.toJSON ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.tojson>
  static func plainTimeToJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "toJSON")
    return runtime.stringValue(time.string(digits: nil).utf16)
  }

  /// Temporal.PlainTime.prototype.toLocaleString ( [ locales [ , options ]
  /// ] ), through Intl.DateTimeFormat.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.tolocalestring>
  static func plainTimeToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    _ = try runtime.thisPlainTime(call, "toLocaleString")
    return try runtime.temporalLocaleString(call.this, call, required: .time, defaults: .time)
  }
}
