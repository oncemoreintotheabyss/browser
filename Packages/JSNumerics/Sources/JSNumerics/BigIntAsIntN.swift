/// The steps of BigInt.asUintN ( bits, bigint ) after ToIndex and ToBigInt:
/// `bigInt` modulo 2^bits, or `nil` when that is wider than
/// `BigInteger.maximumBitWidth` (only possible for a negative `bigInt`).
///
/// ECMA-262 section 21.2.2.2: <https://tc39.es/ecma262/#sec-bigint.asuintn>
public func bigIntAsUIntN(bits: Int, _ bigInt: BigInteger) -> BigInteger? {
  precondition(bits >= 0, "A bit count is not negative")
  let low = bigInt.magnitude.truncated(toBitWidth: bits)
  guard bigInt.isNegative, !low.isZero else {
    return BigInteger(isNegative: false, magnitude: low)
  }
  guard bits <= BigInteger.maximumBitWidth else { return nil }
  return BigInteger(isNegative: false, magnitude: BigNatural.powerOfTwo(bits) - low)
}

/// The steps of BigInt.asIntN ( bits, bigint ) after ToIndex and ToBigInt:
/// `bigInt` modulo 2^bits, read as a signed `bits`-bit integer. Never wider
/// than `bigInt`.
///
/// ECMA-262 section 21.2.2.1: <https://tc39.es/ecma262/#sec-bigint.asintn>
public func bigIntAsIntN(bits: Int, _ bigInt: BigInteger) -> BigInteger {
  precondition(bits >= 0, "A bit count is not negative")
  if bits == 0 { return .zero }
  // Below 2^(bits - 1) in absolute value, it is its own result.
  if bigInt.magnitude.bitWidth < bits { return bigInt }
  // Here `bits` is at most the magnitude's width, so this is never nil.
  guard let unsigned = bigIntAsUIntN(bits: bits, bigInt) else { return bigInt }
  guard unsigned.magnitude.bitWidth == bits else { return unsigned }
  return BigInteger(isNegative: true, magnitude: BigNatural.powerOfTwo(bits) - unsigned.magnitude)
}
