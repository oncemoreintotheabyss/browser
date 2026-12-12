/// A natural number of any size, for the conversions that need exact
/// arithmetic on values far outside what a machine integer holds.
///
/// It is also the magnitude of a `BigInteger`, the engine's BigInt.
struct BigNatural: Hashable, Sendable {
  /// The value in base 2^32, least significant limb first, with no zero limbs
  /// at the most significant end. Zero has no limbs.
  private(set) var limbs: [UInt32] = []

  /// Zero.
  init() {}

  init(_ value: UInt64) {
    limbs = [UInt32(truncatingIfNeeded: value), UInt32(truncatingIfNeeded: value >> 32)]
    removeLeadingZeroLimbs()
  }

  /// The value of limbs in base 2^32, least significant first. Zero limbs at
  /// the most significant end are allowed and dropped.
  init(limbs: [UInt32]) {
    self.limbs = limbs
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

  /// Replaces the value with `self + other`.
  mutating func add(_ other: BigNatural) {
    var carry: UInt64 = 0
    for index in 0..<max(limbs.count, other.limbs.count) {
      if index == limbs.count { limbs.append(0) }
      let otherLimb = index < other.limbs.count ? other.limbs[index] : 0
      let sum = UInt64(limbs[index]) + UInt64(otherLimb) + carry
      limbs[index] = UInt32(truncatingIfNeeded: sum)
      carry = sum >> 32
    }
    if carry != 0 { limbs.append(UInt32(carry)) }
  }

  /// Replaces the value with `self - other`, which must not be negative.
  mutating func subtract(_ other: BigNatural) {
    precondition(other <= self, "A natural number cannot go below zero")
    var borrow: Int64 = 0
    for index in limbs.indices {
      let otherLimb = index < other.limbs.count ? other.limbs[index] : 0
      var difference = Int64(limbs[index]) - Int64(otherLimb) - borrow
      borrow = difference < 0 ? 1 : 0
      if difference < 0 { difference += 1 << 32 }
      limbs[index] = UInt32(difference)
    }
    removeLeadingZeroLimbs()
  }

  /// Replaces the value with `self × base^exponent`.
  mutating func multiply(by base: UInt32, toThePower exponent: Int) {
    let chunk = Self.largestPower(of: base)
    var remaining = exponent
    while remaining >= chunk.exponent {
      multiply(by: chunk.power)
      remaining -= chunk.exponent
    }
    for _ in 0..<remaining {
      multiply(by: base)
    }
  }

  /// Replaces the value with the quotient of `self ÷ divisor` and returns the
  /// remainder.
  mutating func divide(by divisor: UInt32) -> UInt32 {
    var remainder: UInt64 = 0
    for index in limbs.indices.reversed() {
      let dividend = remainder << 32 | UInt64(limbs[index])
      limbs[index] = UInt32(dividend / UInt64(divisor))
      remainder = dividend % UInt64(divisor)
    }
    removeLeadingZeroLimbs()
    return UInt32(remainder)
  }

  /// The digits of the value in the given radix, most significant first, as
  /// digit values. Zero has no digits.
  func digits(radix: UInt32) -> [UInt8] {
    let chunk = Self.largestPower(of: radix)
    var quotient = self
    var leastSignificantFirst: [UInt8] = []
    while !quotient.isZero {
      var remainder = quotient.divide(by: chunk.power)
      // Every chunk but the most significant one stands for exactly
      // `chunk.exponent` digits, leading zeros included.
      for _ in 0..<chunk.exponent {
        leastSignificantFirst.append(UInt8(remainder % radix))
        remainder /= radix
      }
    }
    while leastSignificantFirst.last == 0 { leastSignificantFirst.removeLast() }
    return leastSignificantFirst.reversed()
  }

  /// The largest power of `base` that fits a limb, and its exponent.
  private static func largestPower(of base: UInt32) -> (power: UInt32, exponent: Int) {
    var power = base
    var exponent = 1
    while power <= UInt32.max / base {
      power *= base
      exponent += 1
    }
    return (power, exponent)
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

extension BigNatural: Comparable {
  static func < (left: BigNatural, right: BigNatural) -> Bool {
    if left.limbs.count != right.limbs.count { return left.limbs.count < right.limbs.count }
    for index in left.limbs.indices.reversed() where left.limbs[index] != right.limbs[index] {
      return left.limbs[index] < right.limbs[index]
    }
    return false
  }
}
