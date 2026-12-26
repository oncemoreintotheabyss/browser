import JSHeap

/// Temporal.Duration.prototype's string conversions.
extension JSRuntime {
  /// Temporal.Duration.prototype.toString ( [ options ] ).
  ///
  /// Temporal section 7.3.22: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.tostring>
  static func durationToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDuration(call, "toString")
    let options = try runtime.temporalOptions(runtime.argument(call, 0))
    let digits = try runtime.fractionalSecondDigits(options)
    let mode = try runtime.roundingMode(options, fallback: .trunc)
    let smallestUnit = try runtime.unitOption(options, "smallestUnit")
    let precision = try runtime.secondsPrecision(smallestUnit, digits: digits)
    if precision.increment == 1 {
      return runtime.stringValue(record.formatted(fractionalDigits: precision.digits).utf16)
    }
    let time = mode.round(record.timeNanoseconds, toIncrement: precision.increment)
    let rounded = record.withTime(time, balancedFrom: min(record.defaultLargestUnit, .second))
    guard time.magnitude < DurationRecord.maximumTimeDuration.magnitude, rounded.isValid else {
      throw runtime.makeError(.rangeError, "The rounded duration is out of range")
    }
    return runtime.stringValue(rounded.formatted(fractionalDigits: precision.digits).utf16)
  }

  /// Temporal.Duration.prototype.toJSON ( ).
  ///
  /// Temporal section 7.3.23: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.tojson>
  static func durationToJSON(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDuration(call, "toJSON")
    return runtime.stringValue(record.formatted(fractionalDigits: nil).utf16)
  }

  /// Temporal.Duration.prototype.toLocaleString ( [ locales [ , options ]
  /// ] ), as ECMA-402 has it: the duration formatted by a new
  /// Intl.DurationFormat of the locales and options.
  ///
  /// Temporal section 7.3.24: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.tolocalestring>
  static func durationToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let duration = try runtime.thisDuration(call, "toLocaleString")
    let format = try runtime.durationFormatRecord(
      runtime.argument(call, 0), runtime.argument(call, 1))
    let parts = runtime.durationFormatParts(format, duration)
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// ValidateTemporalUnitValue for a time unit no larger than a second,
  /// then ToSecondsStringPrecisionRecord: the fractional digits to show
  /// (nil for as many as needed) and the nanoseconds to round to.
  ///
  /// Temporal section 13.16: <https://tc39.es/proposal-temporal/#sec-temporal-tosecondsstringprecisionrecord>
  mutating func secondsPrecision(_ smallestUnit: TemporalUnitChoice?, digits: Int?)
    throws(JSThrow) -> (digits: Int?, increment: Int128)
  {
    switch smallestUnit {
    case .unit(.second): return (0, 1_000_000_000)
    case .unit(.millisecond): return (3, 1_000_000)
    case .unit(.microsecond): return (6, 1_000)
    case .unit(.nanosecond): return (9, 1)
    case .some:
      throw makeError(.rangeError, "smallestUnit must be second or smaller")
    case nil:
      guard let digits else { return (nil, 1) }
      var increment: Int128 = 1
      for _ in digits..<9 { increment *= 10 }
      return (digits, increment)
    }
  }
}
