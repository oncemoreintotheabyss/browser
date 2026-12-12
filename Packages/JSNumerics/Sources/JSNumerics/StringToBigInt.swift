/// StringToBigInt ( str ): the BigInt that `BigInt("...")` and the other
/// implicit conversions give a String, or `nil` where the specification
/// returns undefined (and the caller throws a SyntaxError).
///
/// `string` is the String's UTF-16 code units. White space and line
/// terminators around the integer are ignored; an empty or all-white-space
/// String is 0. What remains must be, in full, a decimal integer with an
/// optional sign ("-12", "007") or an unsigned binary, octal or hexadecimal
/// integer ("0b101", "0o17", "0xFF"). Numeric separators, a fraction, an
/// exponent, "Infinity" and the `n` suffix are not allowed.
///
/// ECMA-262 section 7.1.14: <https://tc39.es/ecma262/#sec-stringtobigint>
public func stringToBigInt(_ string: some BidirectionalCollection<UInt16>) -> BigInteger? {
  let literal = string.trimmingStrWhiteSpace()
  guard let first = literal.first else { return .zero }

  let afterZero = literal.dropFirst()
  if first == CodeUnit.digitZero, let radixIndicator = afterZero.first {
    switch radixIndicator {
    case CodeUnit.lowercaseB, CodeUnit.uppercaseB:
      return bigIntLiteralValue(afterZero.dropFirst(), radix: 2)
    case CodeUnit.lowercaseO, CodeUnit.uppercaseO:
      return bigIntLiteralValue(afterZero.dropFirst(), radix: 8)
    case CodeUnit.lowercaseX, CodeUnit.uppercaseX:
      return bigIntLiteralValue(afterZero.dropFirst(), radix: 16)
    default: break
    }
  }

  let isNegative = first == CodeUnit.hyphenMinus
  let digits = isNegative || first == CodeUnit.plusSign ? afterZero : literal
  guard let magnitude = bigIntLiteralValue(digits, radix: 10) else { return nil }
  return isNegative ? -magnitude : magnitude
}

/// The value of an integer's digits in `radix`, from 2 to 36, with no sign,
/// prefix, separators, or suffix: what the compiler gets from a BigInt
/// literal. `nil` when there are no digits or one is not a digit of `radix`.
///
/// This is the MV of a BigIntLiteral without its `n`.
/// ECMA-262 section 12.9.3: <https://tc39.es/ecma262/#sec-literals-numeric-literals>
public func bigIntLiteralValue(_ digits: some Collection<UInt16>, radix: Int) -> BigInteger? {
  precondition((2...36).contains(radix), "A radix is from 2 to 36")
  guard !digits.isEmpty else { return nil }
  var magnitude = BigNatural()
  for codeUnit in digits {
    guard let digit = CodeUnit.digitValue(codeUnit), digit < radix else { return nil }
    magnitude.multiply(by: UInt32(radix), adding: digit)
  }
  return BigInteger(isNegative: false, magnitude: magnitude)
}
