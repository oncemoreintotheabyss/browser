/// TemporalDurationToString: a duration as an ISO 8601 string.
extension DurationRecord {
  /// The duration as an ISO 8601 string, its seconds with `digits`
  /// fractional digits, or as few as it needs when nil.
  ///
  /// Temporal section 7.5.40: <https://tc39.es/proposal-temporal/#sec-temporal-temporaldurationtostring>
  func formatted(fractionalDigits digits: Int?) -> String {
    var datePart = ""
    for (value, designator) in [(years, "Y"), (months, "M"), (weeks, "W"), (days, "D")]
    where value != 0 {
      datePart += Self.decimal(value) + designator
    }
    var timePart = ""
    for (value, designator) in [(hours, "H"), (minutes, "M")] where value != 0 {
      timePart += Self.decimal(value) + designator
    }
    let subMinute = subMinuteNanoseconds.magnitude
    if subMinute != 0 || defaultLargestUnit >= .second || digits != nil {
      let fraction = Self.fractionalSeconds(Int128(subMinute % 1_000_000_000), digits: digits)
      timePart += String(subMinute / 1_000_000_000) + fraction + "S"
    }
    let sign = sign < 0 ? "-" : ""
    return sign + "P" + datePart + (timePart.isEmpty ? "" : "T" + timePart)
  }

  /// DefaultTemporalLargestUnit: the largest unit with a nonzero field, or
  /// nanosecond.
  ///
  /// Temporal section 7.5.25: <https://tc39.es/proposal-temporal/#sec-temporal-defaulttemporallargestunit>
  var defaultLargestUnit: TemporalUnit {
    let fields = values
    return TemporalUnit.allCases.first { fields[$0.rawValue] != 0 } ?? .nanosecond
  }

  /// The seconds and smaller fields together, in nanoseconds.
  var subMinuteNanoseconds: Int128 {
    let units: [(Double, Int128)] = [
      (seconds, 1_000_000_000), (milliseconds, 1_000_000), (microseconds, 1_000),
      (nanoseconds, 1),
    ]
    return units.reduce(0) { $0 + Int128($1.0) * $1.1 }
  }

  /// The magnitude of an integral field in decimal digits.
  static func decimal(_ value: Double) -> String {
    String(Int128(value).magnitude)
  }

  /// FormatFractionalSeconds: "." and the digits of a fraction of a
  /// second, or nothing.
  ///
  /// Temporal section 13.24: <https://tc39.es/proposal-temporal/#sec-temporal-formatfractionalseconds>
  static func fractionalSeconds(_ nanoseconds: Int128, digits: Int?) -> String {
    let padded = String(String(nanoseconds).reversed()).padding(
      toLength: 9, withPad: "0", startingAt: 0)
    var fraction = String(padded.reversed())
    if let digits {
      fraction = String(fraction.prefix(digits))
    } else {
      while fraction.hasSuffix("0") { fraction.removeLast() }
    }
    return fraction.isEmpty ? "" : "." + fraction
  }
}
