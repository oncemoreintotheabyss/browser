/// The NumericValue of a NumericLiteral that stands for a Number.
///
/// ECMA-262 section 12.9.3.3: <https://tc39.es/ecma262/#sec-numericvalue>
public struct NumericLiteralValue: Equatable, Sendable {
  /// The Number the literal stands for: its mathematical value rounded once
  /// to the nearest Number.
  public var value: Double

  /// Whether the literal is a LegacyOctalIntegerLiteral ("010", which is 8) or
  /// a NonOctalDecimalIntegerLiteral ("089", "08.5"). Both are a Syntax Error
  /// in strict mode code, which is for the caller to report.
  ///
  /// ECMA-262 section 12.9.3.1: <https://tc39.es/ecma262/#sec-numeric-literals-early-errors>
  public var isLegacy: Bool

  public init(value: Double, isLegacy: Bool) {
    self.value = value
    self.isLegacy = isLegacy
  }
}

/// The value of the source text of a NumericLiteral, given as UTF-16 code
/// units, or `nil` when the text is not, in full, a NumericLiteral that stands
/// for a Number.
///
/// Accepted are decimal literals ("1_000", ".5e-3", "1."), binary, octal and
/// hexadecimal integers ("0b1010", "0o17", "0xFF"), all with numeric
/// separators between digits, and the legacy forms ("010", "089"). There is no
/// sign: in "-1" the minus is an operator. Decimal values are correctly
/// rounded, which is the most RoundMVResult allows, and the others are exact
/// for any number of digits.
///
/// BigInt literals ("10n") give `nil`; they are not this function's business.
/// So does everything the lexer must check around a literal, such as an
/// identifier or digit directly after it.
///
/// ECMA-262 section 12.9.3: <https://tc39.es/ecma262/#sec-literals-numeric-literals>
public func numericLiteralValue(_ literal: some Collection<UInt16>) -> NumericLiteralValue? {
  let afterFirst = literal.dropFirst()
  if literal.first == CodeUnit.digitZero, let second = afterFirst.first {
    switch second {
    case CodeUnit.lowercaseB, CodeUnit.uppercaseB:
      return nonDecimalIntegerLiteralValue(digits: afterFirst.dropFirst(), bitsPerDigit: 1)
    case CodeUnit.lowercaseO, CodeUnit.uppercaseO:
      return nonDecimalIntegerLiteralValue(digits: afterFirst.dropFirst(), bitsPerDigit: 3)
    case CodeUnit.lowercaseX, CodeUnit.uppercaseX:
      return nonDecimalIntegerLiteralValue(digits: afterFirst.dropFirst(), bitsPerDigit: 4)
    case CodeUnit.digitZero...CodeUnit.digitNine:
      return legacyLiteralValue(literal)
    case CodeUnit.lowLine:
      // A separator may follow a NonZeroDigit, never a leading zero.
      return nil
    default:
      break
    }
  }
  return decimalLiteralValue(literal, isLegacy: false)
}

/// The value of a DecimalLiteral, with separators allowed between digits.
private func decimalLiteralValue(
  _ literal: some Collection<UInt16>,
  isLegacy: Bool
) -> NumericLiteralValue? {
  var scanner = DecimalLiteralScanner(literal, allowsSeparators: true)
  guard let decimal = scanner.scan(), decimal.end == literal.endIndex else { return nil }
  return NumericLiteralValue(value: decimal.value, isLegacy: isLegacy)
}

/// The value of the BinaryDigits, OctalDigits or HexDigits of a
/// NonDecimalIntegerLiteral[+Sep]: one or more digits, with single
/// separators between digits only.
private func nonDecimalIntegerLiteralValue(
  digits codeUnits: some Collection<UInt16>,
  bitsPerDigit: Int
) -> NumericLiteralValue? {
  let radix = UInt32(1 << bitsPerDigit)
  var digits: [UInt32] = []
  var previousWasSeparator = true
  for codeUnit in codeUnits {
    if codeUnit == CodeUnit.lowLine {
      // Not first, and not after another separator.
      guard !previousWasSeparator else { return nil }
      previousWasSeparator = true
    } else {
      guard let digit = CodeUnit.digitValue(codeUnit), digit < radix else { return nil }
      digits.append(digit)
      previousWasSeparator = false
    }
  }
  // Not empty, and not ending with a separator.
  guard !previousWasSeparator else { return nil }
  let value = powerOfTwoRadixIntegerValue(digits: digits, bitsPerDigit: bitsPerDigit)
  return NumericLiteralValue(value: value, isLegacy: false)
}

/// The value of a literal that starts with "0" and another digit. When every
/// digit of that first run is octal it is a LegacyOctalIntegerLiteral, which
/// must end there. Otherwise the run is a NonOctalDecimalIntegerLiteral: a
/// decimal integer that may go on to have a fraction and an exponent, but
/// takes no separators itself.
private func legacyLiteralValue(_ literal: some Collection<UInt16>) -> NumericLiteralValue? {
  let leadingDigits = literal.prefix { (CodeUnit.digitZero...CodeUnit.digitNine).contains($0) }
  let octalDigits = leadingDigits.compactMap { codeUnit -> UInt32? in
    guard let digit = CodeUnit.digitValue(codeUnit), digit < 8 else { return nil }
    return digit
  }

  if octalDigits.count == leadingDigits.count {
    guard leadingDigits.endIndex == literal.endIndex else { return nil }
    let value = powerOfTwoRadixIntegerValue(digits: octalDigits, bitsPerDigit: 3)
    return NumericLiteralValue(value: value, isLegacy: true)
  }

  let afterDigits = literal[leadingDigits.endIndex...]
  guard afterDigits.first != CodeUnit.lowLine else { return nil }
  return decimalLiteralValue(literal, isLegacy: true)
}
