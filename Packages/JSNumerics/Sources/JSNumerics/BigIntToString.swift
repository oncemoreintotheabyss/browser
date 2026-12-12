/// BigInt::toString ( x, radix ): the digits of `bigInt` in `radix`, from 2
/// to 36, with lowercase letters and a leading "-" when it is negative.
///
/// ECMA-262 section 6.1.6.2.23: <https://tc39.es/ecma262/#sec-numeric-types-bigint-tostring>
public func bigIntToString(_ bigInt: BigInteger, radix: Int = 10) -> String {
  precondition((2...36).contains(radix), "A radix is from 2 to 36")
  let digits = bigInt.magnitude.digits(radix: UInt32(radix))
  guard !digits.isEmpty else { return "0" }
  let sign: [UInt8] = bigInt.isNegative ? [UInt8(ascii: "-")] : []
  return asciiString(sign + digits.map(digitCharacter))
}
