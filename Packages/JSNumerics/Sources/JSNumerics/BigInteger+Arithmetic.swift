extension BigInteger: Comparable {
  /// BigInt::lessThan ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.12: <https://tc39.es/ecma262/#sec-numeric-types-bigint-lessThan>
  public static func < (left: BigInteger, right: BigInteger) -> Bool {
    if left.isNegative != right.isNegative { return left.isNegative }
    return left.isNegative ? right.magnitude < left.magnitude : left.magnitude < right.magnitude
  }
}

extension BigInteger {
  /// BigInt::unaryMinus ( x ).
  ///
  /// ECMA-262 section 6.1.6.2.1: <https://tc39.es/ecma262/#sec-numeric-types-bigint-unaryMinus>
  public static prefix func - (operand: BigInteger) -> BigInteger {
    BigInteger(isNegative: !operand.isNegative, magnitude: operand.magnitude)
  }

  /// BigInt::add ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.7: <https://tc39.es/ecma262/#sec-numeric-types-bigint-add>
  public static func + (left: BigInteger, right: BigInteger) -> BigInteger {
    if left.isNegative == right.isNegative {
      return BigInteger(isNegative: left.isNegative, magnitude: left.magnitude + right.magnitude)
    }
    if left.magnitude >= right.magnitude {
      return BigInteger(isNegative: left.isNegative, magnitude: left.magnitude - right.magnitude)
    }
    return BigInteger(isNegative: right.isNegative, magnitude: right.magnitude - left.magnitude)
  }

  /// BigInt::subtract ( x, y ).
  ///
  /// ECMA-262 section 6.1.6.2.8: <https://tc39.es/ecma262/#sec-numeric-types-bigint-subtract>
  public static func - (left: BigInteger, right: BigInteger) -> BigInteger {
    left + -right
  }

  /// BigInt::multiply ( x, y ), or `nil` when the product would be wider
  /// than `maximumBitWidth`.
  ///
  /// ECMA-262 section 6.1.6.2.4: <https://tc39.es/ecma262/#sec-numeric-types-bigint-multiply>
  public func multiplied(by other: BigInteger) -> BigInteger? {
    // A product is as wide as its factors together, or one bit less.
    guard magnitude.bitWidth + other.magnitude.bitWidth <= Self.maximumBitWidth + 1 else {
      return nil
    }
    let product = magnitude * other.magnitude
    guard product.bitWidth <= Self.maximumBitWidth else { return nil }
    return BigInteger(isNegative: isNegative != other.isNegative, magnitude: product)
  }

  /// BigInt::divide ( x, y ) and BigInt::remainder ( n, d ): the quotient
  /// rounded toward zero, and the remainder with the sign of `self`. The
  /// divisor must not be zero; the caller throws the RangeError first.
  ///
  /// ECMA-262 sections 6.1.6.2.5 and 6.1.6.2.6:
  /// <https://tc39.es/ecma262/#sec-numeric-types-bigint-divide>
  public func quotientAndRemainder(
    dividingBy divisor: BigInteger
  ) -> (quotient: BigInteger, remainder: BigInteger) {
    let (quotient, remainder) = magnitude.quotientAndRemainder(dividingBy: divisor.magnitude)
    return (
      BigInteger(isNegative: isNegative != divisor.isNegative, magnitude: quotient),
      BigInteger(isNegative: isNegative, magnitude: remainder)
    )
  }

  /// BigInt::exponentiate ( base, exponent ), or `nil` for the RangeError of
  /// a negative exponent and when the power would be wider than
  /// `maximumBitWidth`.
  ///
  /// ECMA-262 section 6.1.6.2.3: <https://tc39.es/ecma262/#sec-numeric-types-bigint-exponentiate>
  public func raised(to exponent: BigInteger) -> BigInteger? {
    guard !exponent.isNegative else { return nil }
    if exponent.isZero { return BigInteger(1) }
    if magnitude.bitWidth <= 1 {
      // 0, 1, and -1 stay as they are, but -1 to an even power is 1.
      let isOdd = exponent.magnitude.limbs[0] & 1 == 1
      return BigInteger(isNegative: isNegative && isOdd, magnitude: magnitude)
    }
    guard let count = exponent.intValue, count <= Self.maximumBitWidth else { return nil }
    let powerOfTwoExponent = magnitude.bitWidth - 1
    // The power is at least 2^(powerOfTwoExponent × count).
    guard powerOfTwoExponent * count < Self.maximumBitWidth else { return nil }
    if magnitude == BigNatural.powerOfTwo(powerOfTwoExponent) {
      // (±2^k)^count is a shift, and the common case of 2n ** n.
      let isOdd = count & 1 == 1
      let one = BigInteger(isNegative: isNegative && isOdd, magnitude: BigNatural(1))
      return one.shiftedLeft(by: BigInteger(powerOfTwoExponent * count))
    }
    return raisedBySquaring(to: count)
  }

  /// `self` to the power `count`, by repeated squaring, or `nil` when a
  /// product would be wider than `maximumBitWidth`.
  private func raisedBySquaring(to count: Int) -> BigInteger? {
    var result = BigInteger(1)
    var square = self
    var remaining = count
    while true {
      if remaining & 1 == 1 {
        guard let product = result.multiplied(by: square) else { return nil }
        result = product
      }
      remaining >>= 1
      if remaining == 0 { return result }
      guard let squared = square.multiplied(by: square) else { return nil }
      square = squared
    }
  }
}
