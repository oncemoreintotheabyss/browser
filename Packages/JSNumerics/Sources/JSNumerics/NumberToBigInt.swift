/// NumberToBigInt ( number ): the BigInt with the same mathematical value as
/// an integral Number, or `nil` for the RangeError of a Number that is not
/// integral (a fraction, NaN, or an infinity). Both zeros give 0.
///
/// ECMA-262 section 21.2.1.1.1: <https://tc39.es/ecma262/#sec-numbertobigint>
public func numberToBigInt(_ number: Double) -> BigInteger? {
  guard number.isFinite, number == number.rounded(.towardZero) else { return nil }
  let absolute = number.magnitude
  if absolute < 0x1p64 {
    return BigInteger(isNegative: number < 0, magnitude: BigNatural(UInt64(absolute)))
  }
  // A Number this large is its 53-bit significand times a power of two.
  let significand = UInt64(absolute.significandBitPattern) | 1 << 52
  let magnitude = BigNatural(significand).shiftedLeft(by: Int(absolute.exponent) - 52)
  return BigInteger(isNegative: number < 0, magnitude: magnitude)
}

/// 𝔽(ℝ(bigInt)): the Number nearest a BigInt, a tie going to the even
/// significand, and an infinity when it is out of range. This is what
/// `Number(bigInt)` gives.
///
/// ECMA-262 section 21.1.1.1: <https://tc39.es/ecma262/#sec-number-constructor-number-value>
public func bigIntToNumber(_ bigInt: BigInteger) -> Double {
  let magnitude = bigInt.magnitude.roundedToDouble()
  return bigInt.isNegative ? -magnitude : magnitude
}
