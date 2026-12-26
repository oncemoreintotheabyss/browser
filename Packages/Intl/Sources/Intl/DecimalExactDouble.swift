extension DecimalValue {
  /// The exact value of a finite Double, every digit of its binary
  /// fraction: ECMA-262's ℝ(x), where Number::toString gives only the
  /// shortest digits that read back as the same Double. Nil for an
  /// infinity or not-a-number.
  public init?(exactly value: Double) {
    guard value.isFinite else { return nil }
    let bits = value.magnitude.bitPattern
    let biasedExponent = Int(bits >> 52)
    let fraction = bits & ((1 << 52) - 1)
    let integer = biasedExponent == 0 ? fraction : fraction | (1 << 52)
    let power = biasedExponent == 0 ? -1074 : biasedExponent - 1075
    var digits: [UInt8] = String(integer).reversed().compactMap {
      $0.wholeNumberValue.map(UInt8.init)
    }
    for _ in 0..<power.magnitude {
      Self.multiply(&digits, by: power >= 0 ? 2 : 5)
    }
    self.init(
      isNegative: value.sign == .minus, digits: digits.reversed(), exponent: min(power, 0))
  }

  /// Multiplies digits, the least first, by a small factor.
  private static func multiply(_ digits: inout [UInt8], by factor: Int) {
    var carry = 0
    for index in digits.indices {
      let product = Int(digits[index]) * factor + carry
      digits[index] = UInt8(product % 10)
      carry = product / 10
    }
    while carry > 0 {
      digits.append(UInt8(carry % 10))
      carry /= 10
    }
  }
}
