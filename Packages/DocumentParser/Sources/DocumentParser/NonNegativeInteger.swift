/// The rules for parsing non-negative integers.
///
/// https://html.spec.whatwg.org/multipage/common-microsyntaxes.html#rules-for-parsing-non-negative-integers
enum NonNegativeInteger {
  /// The value, or nil on an error. A value too large for `Int` saturates.
  static func parse(_ input: String) -> Int? {
    var scalars = Substring(input).unicodeScalars.drop { isASCIIWhitespace($0) }
    var isNegative = false
    if scalars.first == "-" {
      isNegative = true
      scalars = scalars.dropFirst()
    } else if scalars.first == "+" {
      scalars = scalars.dropFirst()
    }
    let digits = scalars.prefix { ("0"..."9").contains($0) }
    guard !digits.isEmpty else { return nil }
    var value = 0
    for digit in digits {
      let (product, multiplyOverflow) = value.multipliedReportingOverflow(by: 10)
      let (sum, addOverflow) = product.addingReportingOverflow(Int(digit.value - 0x30))
      value = multiplyOverflow || addOverflow ? Int.max : sum
    }
    // "-0" parses as zero, which is not negative.
    guard !isNegative || value == 0 else { return nil }
    return value
  }

  /// https://infra.spec.whatwg.org/#ascii-whitespace
  private static func isASCIIWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == " " || scalar == "\t" || scalar == "\n" || scalar == "\u{0C}" || scalar == "\r"
  }
}
