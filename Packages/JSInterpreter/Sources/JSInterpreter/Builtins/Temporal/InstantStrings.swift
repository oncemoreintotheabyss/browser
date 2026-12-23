import JSHeap

/// Temporal.Instant.prototype's string conversions, in UTC.
extension JSRuntime {
  /// Temporal.Instant.prototype.toString ( [ options ] ).
  ///
  /// Temporal section 8.3.11: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.tostring>
  static func instantToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let digits = try runtime.fractionalSecondDigits(options)
    let mode = try runtime.roundingMode(options, fallback: .trunc)
    let smallestUnit = try runtime.unitOption(options, "smallestUnit")
    var timeZoneOption = JSValue.undefined
    if let options {
      timeZoneOption = try runtime.get(
        options, runtime.heap.propertyKey("timeZone"), receiver: .object(options))
    }
    let showsSeconds = smallestUnit != .unit(.minute)
    let precision =
      showsSeconds
      ? try runtime.secondsPrecision(smallestUnit, digits: digits)
      : (digits: nil, increment: TemporalUnit.minute.nanoseconds)
    let timeZone =
      timeZoneOption.isUndefined ? nil : try runtime.toTemporalTimeZone(timeZoneOption)
    let rounded = mode.roundAsIfPositive(nanoseconds, toIncrement: precision.increment)
    guard EpochNanoseconds.isValid(rounded) else {
      throw runtime.makeError(.rangeError, "The rounded instant is out of range")
    }
    let text = Self.isoString(
      rounded, digits: precision.digits, showsSeconds: showsSeconds, timeZone: timeZone)
    return runtime.stringValue(text.utf16)
  }

  /// Temporal.Instant.prototype.toJSON ( ).
  ///
  /// Temporal section 8.3.13: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.tojson>
  static func instantToJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "toJSON")
    return runtime.stringValue(Self.isoString(nanoseconds, digits: nil).utf16)
  }

  /// Temporal.Instant.prototype.toLocaleString ( [ locales [ , options ] ]
  /// ), without ECMA-402: the same string as toJSON.
  ///
  /// Temporal section 8.3.12: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.tolocalestring>
  static func instantToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "toLocaleString")
    return runtime.stringValue(Self.isoString(nanoseconds, digits: nil).utf16)
  }

  /// TemporalInstantToString: the date and time in `timeZone`, then its
  /// offset, or in UTC, then "Z".
  ///
  /// Temporal section 8.5.9: <https://tc39.es/proposal-temporal/#sec-temporal-temporalinstanttostring>
  static func isoString(
    _ nanoseconds: Int128, digits: Int?, showsSeconds: Bool = true,
    timeZone: TemporalTimeZone? = nil
  ) -> String {
    let offset = timeZone?.offsetNanoseconds(at: nanoseconds) ?? 0
    let suffix = timeZone == nil ? "Z" : TemporalTimeZone.formatOffset(offset)
    let local = nanoseconds + offset
    let milliseconds = Double(floorDivide(local, 1_000_000))
    let subMillisecond = local - Int128(milliseconds) * 1_000_000
    let date = [
      padISOYear(TimeValue.yearFromTime(milliseconds)),
      pad(TimeValue.monthFromTime(milliseconds) + 1),
      pad(TimeValue.dateFromTime(milliseconds)),
    ].joined(separator: "-")
    var time =
      pad(TimeValue.hourFromTime(milliseconds)) + ":"
      + pad(TimeValue.minuteFromTime(milliseconds))
    if showsSeconds {
      let fraction =
        Int128(TimeValue.millisecondFromTime(milliseconds)) * 1_000_000 + subMillisecond
      time +=
        ":" + pad(TimeValue.secondFromTime(milliseconds))
        + DurationRecord.fractionalSeconds(fraction, digits: digits)
    }
    return date + "T" + time + suffix
  }

  /// PadISOYear: four digits, or a sign and six digits outside 0...9999.
  ///
  /// Temporal section 13.33: <https://tc39.es/proposal-temporal/#sec-temporal-padisoyear>
  static func padISOYear(_ year: Double) -> String {
    if year >= 0 && year <= 9999 { return pad(year, width: 4) }
    return (year > 0 ? "+" : "-") + pad(abs(year), width: 6)
  }

  /// A whole number with leading zeros to `width` digits.
  static func pad(_ value: Double, width: Int = 2) -> String {
    let digits = String(Int(value))
    return String(repeating: "0", count: max(0, width - digits.count)) + digits
  }
}
