/// The bitwise operations treat a BigInt as an infinitely long two's
/// complement bit string.
extension BigInteger {
  /// BigInt::bitwiseNOT ( x ): -x - 1.
  ///
  /// ECMA-262 section 6.1.6.2.2: <https://tc39.es/ecma262/#sec-numeric-types-bigint-bitwiseNOT>
  public static prefix func ~ (operand: BigInteger) -> BigInteger {
    -operand - BigInteger(1)
  }

  /// BigInt::bitwiseAND ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.18: <https://tc39.es/ecma262/#sec-numeric-types-bigint-bitwiseAND>
  public static func & (left: BigInteger, right: BigInteger) -> BigInteger {
    bitwise(left, right) { $0 & $1 }
  }

  /// BigInt::bitwiseOR ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.20: <https://tc39.es/ecma262/#sec-numeric-types-bigint-bitwiseOR>
  public static func | (left: BigInteger, right: BigInteger) -> BigInteger {
    bitwise(left, right) { $0 | $1 }
  }

  /// BigInt::bitwiseXOR ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.19: <https://tc39.es/ecma262/#sec-numeric-types-bigint-bitwiseXOR>
  public static func ^ (left: BigInteger, right: BigInteger) -> BigInteger {
    bitwise(left, right) { $0 ^ $1 }
  }

  /// BigInt::leftShift ( x, y ): `self × 2^count`, a right shift when
  /// `count` is negative, or `nil` when the result would be wider than
  /// `maximumBitWidth`.
  ///
  /// ECMA-262 section 6.1.6.2.9: <https://tc39.es/ecma262/#sec-numeric-types-bigint-leftShift>
  public func shiftedLeft(by count: BigInteger) -> BigInteger? {
    if count.isNegative { return shiftedRight(by: -count) }
    if isZero { return self }
    guard let bits = count.intValue, bits <= Self.maximumBitWidth - magnitude.bitWidth else {
      return nil
    }
    return BigInteger(isNegative: isNegative, magnitude: magnitude.shiftedLeft(by: bits))
  }

  /// BigInt::signedRightShift ( x, y ): `self ÷ 2^count` rounded toward
  /// negative infinity, a left shift when `count` is negative, or `nil` when
  /// that left shift's result would be wider than `maximumBitWidth`.
  ///
  /// ECMA-262 section 6.1.6.2.10: <https://tc39.es/ecma262/#sec-numeric-types-bigint-signedRightShift>
  public func shiftedRight(by count: BigInteger) -> BigInteger? {
    if count.isNegative { return shiftedLeft(by: -count) }
    guard let bits = count.intValue, bits < magnitude.bitWidth else {
      return isNegative ? BigInteger(-1) : .zero
    }
    guard isNegative else {
      return BigInteger(isNegative: false, magnitude: magnitude.shiftedRight(by: bits))
    }
    // ⌊-m ÷ 2^bits⌋ is -(⌊(m - 1) ÷ 2^bits⌋ + 1).
    let one = BigNatural(1)
    let shifted = (magnitude - one).shiftedRight(by: bits) + one
    return BigInteger(isNegative: true, magnitude: shifted)
  }

  private static func bitwise(
    _ left: BigInteger,
    _ right: BigInteger,
    _ operation: (UInt32, UInt32) -> UInt32
  ) -> BigInteger {
    // One limb more than either magnitude needs holds the sign.
    let count = max(left.magnitude.limbs.count, right.magnitude.limbs.count) + 1
    let leftLimbs = left.twosComplementLimbs(count: count)
    let rightLimbs = right.twosComplementLimbs(count: count)
    let resultLimbs = zip(leftLimbs, rightLimbs).map(operation)
    guard resultLimbs[count - 1] >> 31 == 1 else {
      return BigInteger(isNegative: false, magnitude: BigNatural(limbs: resultLimbs))
    }
    let magnitude = BigNatural(limbs: resultLimbs.map { ~$0 }) + BigNatural(1)
    return BigInteger(isNegative: true, magnitude: magnitude)
  }

  /// The lowest `count` limbs of the value in two's complement.
  private func twosComplementLimbs(count: Int) -> [UInt32] {
    guard isNegative else { return magnitude.limbs(paddedTo: count) }
    return (magnitude - BigNatural(1)).limbs(paddedTo: count).map { ~$0 }
  }
}
