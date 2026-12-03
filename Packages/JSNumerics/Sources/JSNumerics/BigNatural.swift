/// A natural number of any size, for the conversions that need exact
/// arithmetic on values far outside what a machine integer holds.
///
/// This is not a general big integer: it has only the operations the
/// conversions in this package use, and it is not the engine's BigInt.
struct BigNatural: Equatable, Sendable {
  /// The value in base 2^32, least significant limb first, with no zero limbs
  /// at the most significant end. Zero has no limbs.
  private(set) var limbs: [UInt32] = []

  /// Zero.
  init() {}

  init(_ value: UInt64) {
    limbs = [UInt32(truncatingIfNeeded: value), UInt32(truncatingIfNeeded: value >> 32)]
    removeLeadingZeroLimbs()
  }

  var isZero: Bool { limbs.isEmpty }

  /// The number of bits in the binary representation: zero for zero.
  var bitWidth: Int {
    guard let mostSignificant = limbs.last else { return 0 }
    return limbs.count * 32 - mostSignificant.leadingZeroBitCount
  }

  /// Replaces the value with `self × multiplier + addend`.
  mutating func multiply(by multiplier: UInt32, adding addend: UInt32 = 0) {
    var carry = UInt64(addend)
    for index in limbs.indices {
      let product = UInt64(limbs[index]) * UInt64(multiplier) + carry
      limbs[index] = UInt32(truncatingIfNeeded: product)
      carry = product >> 32
    }
    if carry != 0 { limbs.append(UInt32(carry)) }
    removeLeadingZeroLimbs()
  }

  /// The nearest Double, a tie going to the even significand, and infinity
  /// when the value is out of range.
  func roundedToDouble() -> Double {
    powerOfTwoRadixIntegerValue(digits: limbs.reversed(), bitsPerDigit: 32)
  }

  private mutating func removeLeadingZeroLimbs() {
    while limbs.last == 0 { limbs.removeLast() }
  }
}
