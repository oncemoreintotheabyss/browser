/// StringToNumber ( string ): the Number that `Number("...")`, unary plus and
/// every other implicit conversion give a String.
///
/// `string` is the String's UTF-16 code units. White space and line
/// terminators around the number are ignored; an empty or all-white-space
/// String is `+0`. What remains must be, in full, one of:
///
/// - a decimal literal with an optional sign, any number of leading zeros, and
///   an optional fraction and exponent ("-1.5e3", ".5", "5.", "010");
/// - "Infinity" with an optional sign;
/// - an unsigned binary, octal or hexadecimal integer ("0b101", "0o17",
///   "0xFF").
///
/// Anything else is NaN, including numeric separators, a BigInt suffix and
/// signed non-decimal integers. The result is the mathematical value rounded
/// once to the nearest Number, whatever the number of digits.
///
/// ECMA-262 section 7.1.4.1.1: <https://tc39.es/ecma262/#sec-stringtonumber>
public func stringToNumber(_ string: some BidirectionalCollection<UInt16>) -> Double {
  let literal = string.trimmingStrWhiteSpace()
  guard let first = literal.first else { return 0 }

  if first == CodeUnit.digitZero, let value = nonDecimalIntegerLiteralValue(literal) {
    return value
  }

  var unsigned = literal
  let isNegative = first == CodeUnit.hyphenMinus
  if isNegative || first == CodeUnit.plusSign {
    unsigned = literal.dropFirst()
  }

  let magnitude: Double
  if unsigned.elementsEqual("Infinity".utf16) {
    magnitude = .infinity
  } else {
    var scanner = DecimalLiteralScanner(unsigned, allowsSeparators: false)
    guard let decimal = scanner.scan(), decimal.end == unsigned.endIndex else { return .nan }
    magnitude = decimal.value
  }
  return isNegative ? -magnitude : magnitude
}

/// The value of code units that have the shape of a NonDecimalIntegerLiteral
/// without separators: "0b", "0o" or "0x" in either case, then one or more
/// digits of that radix and nothing else. `nil` when they do not start with
/// such a prefix; NaN when they do but the digits are missing or wrong.
private func nonDecimalIntegerLiteralValue(_ literal: some Collection<UInt16>) -> Double? {
  let afterZero = literal.dropFirst()
  guard let radixIndicator = afterZero.first else { return nil }
  let bitsPerDigit: Int
  switch radixIndicator {
  case CodeUnit.lowercaseB, CodeUnit.uppercaseB: bitsPerDigit = 1
  case CodeUnit.lowercaseO, CodeUnit.uppercaseO: bitsPerDigit = 3
  case CodeUnit.lowercaseX, CodeUnit.uppercaseX: bitsPerDigit = 4
  default: return nil
  }

  let digitCodeUnits = afterZero.dropFirst()
  let radix = UInt32(1 << bitsPerDigit)
  var digits: [UInt32] = []
  digits.reserveCapacity(digitCodeUnits.count)
  for codeUnit in digitCodeUnits {
    guard let digit = CodeUnit.digitValue(codeUnit), digit < radix else { return .nan }
    digits.append(digit)
  }
  guard !digits.isEmpty else { return .nan }
  return powerOfTwoRadixIntegerValue(digits: digits, bitsPerDigit: bitsPerDigit)
}
