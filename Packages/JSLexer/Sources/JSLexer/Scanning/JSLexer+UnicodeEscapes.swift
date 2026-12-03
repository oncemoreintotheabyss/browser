/// Spec: `UnicodeEscapeSequence` and `HexEscapeSequence`, shared by identifiers, strings, and templates.
extension JSLexer {
  /// Scans `u Hex4Digits` or `u{ CodePoint }` at `offset`, which is at the `u`.
  ///
  /// Returns the code point, which may be a surrogate, or `nil` if the escape is malformed or its value
  /// is above U+10FFFF. On `nil` the offset is unspecified; the caller restores it or throws.
  mutating func scanUnicodeEscapeSequence() -> UInt32? {
    offset += 1
    guard peek() == ASCII.leftBrace else { return scanHexadecimalDigits(count: 4) }
    offset += 1
    var value: UInt32 = 0
    var digitCount = 0
    while let byte = peek(), let digit = ASCII.hexadecimalDigitValue(byte) {
      value = value << 4 | UInt32(digit)
      guard value <= 0x10FFFF else { return nil }
      digitCount += 1
      offset += 1
    }
    guard digitCount > 0, peek() == ASCII.rightBrace else { return nil }
    offset += 1
    return value
  }

  /// Scans exactly `count` hexadecimal digits at `offset` and returns their value, or `nil` if there are fewer.
  mutating func scanHexadecimalDigits(count: Int) -> UInt32? {
    var value: UInt32 = 0
    for _ in 0..<count {
      guard let byte = peek(), let digit = ASCII.hexadecimalDigitValue(byte) else { return nil }
      value = value << 4 | UInt32(digit)
      offset += 1
    }
    return value
  }
}
