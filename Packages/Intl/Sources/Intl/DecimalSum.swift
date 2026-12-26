extension DecimalValue {
  /// The exact sum of two values of the same sign, as a duration's units
  /// all have; the sum is negative where either is.
  func addingSameSign(_ other: DecimalValue) -> DecimalValue {
    if other.isZero { return self }
    if isZero { return other }
    let lowest = Swift.min(exponent, other.exponent)
    let first = littleEndianDigits(from: lowest)
    let second = other.littleEndianDigits(from: lowest)
    var sum: [UInt8] = []
    var carry: UInt8 = 0
    for index in 0..<Swift.max(first.count, second.count) {
      let total =
        (index < first.count ? first[index] : 0) + (index < second.count ? second[index] : 0)
        + carry
      sum.append(total % 10)
      carry = total / 10
    }
    if carry > 0 { sum.append(carry) }
    return DecimalValue(
      isNegative: isNegative || other.isNegative, digits: sum.reversed(), exponent: lowest)
  }

  /// The value divided by `10^power`.
  func divided(byPowerOfTen power: Int) -> DecimalValue {
    scaled(byPowerOfTen: -power)
  }

  /// The digits from the one worth `10^lowest` up, the least first.
  private func littleEndianDigits(from lowest: Int) -> [UInt8] {
    Array(repeating: 0, count: exponent - lowest) + digits.reversed()
  }
}
