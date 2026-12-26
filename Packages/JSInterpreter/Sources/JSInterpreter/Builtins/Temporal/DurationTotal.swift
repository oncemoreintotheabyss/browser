import JSHeap

/// Temporal.Duration.prototype.total: relative to a plain date or a
/// ZonedDateTime, or with days of 24 hours.
extension JSRuntime {
  /// Temporal.Duration.prototype.total ( totalOf ).
  ///
  /// Temporal section 7.3.21: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.total>
  static func durationTotal(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let record = try runtime.thisDuration(call, "total")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "unit")
    let relativeTo = try runtime.relativeToOption(options)
    guard let unit = try runtime.unitOption(options, "unit")?.unit else {
      throw runtime.makeError(.rangeError, "total needs a unit")
    }
    switch relativeTo {
    case .zoned(let zoned):
      let target = try runtime.addZoned(zoned, record.internalDuration, isConstrained: true)
      return .number(try runtime.differenceZonedTotal(zoned, to: target, unit: unit))
    case .plain(let relativeTo, let calendar):
      let target = try runtime.target(of: record, relativeTo: relativeTo, calendar: calendar)
      let total = try runtime.differenceTotal(
        from: ISODateTime(date: relativeTo), to: target, unit: unit, calendar: calendar)
      return .number(total)
    case nil:
      break
    }
    if record.defaultLargestUnit < .day || unit < .day {
      throw runtime.makeError(.rangeError, "Totaling years, months, or weeks needs a relativeTo")
    }
    let total = Self.quotient(record.dayAndTimeNanoseconds ?? 0, unit.nanoseconds)
    return .number(total)
  }

  /// The exact quotient of two integers, rounded once to the nearest
  /// double: its decimal digits, cut where no tie between doubles can
  /// fall and marked inexact, are parsed with correct rounding.
  static func quotient(_ dividend: Int128, _ divisor: Int128) -> Double {
    let whole = dividend.magnitude / divisor.magnitude
    var remainder = dividend.magnitude % divisor.magnitude
    var digits = (dividend < 0 ? "-" : "") + String(whole) + "."
    // A tie between doubles of this size has fewer than 120 decimals.
    for _ in 0..<120 where remainder != 0 {
      remainder *= 10
      digits += String(remainder / divisor.magnitude)
      remainder %= divisor.magnitude
    }
    if remainder != 0 { digits += "1" }
    return Double(digits + "0") ?? .nan
  }
}
