/// Spec: "Numeric Literals", and Annex B for `LegacyOctalIntegerLiteral` and
/// `NonOctalDecimalIntegerLiteral`.
extension JSLexer {
  /// Scans a `NumericLiteral` at `offset`, which is at a digit or at a `.` followed by a digit.
  mutating func scanNumericLiteral() throws(JSLexicalError) -> JSNumericLiteral {
    let literal = try scanNumericLiteralBody()
    // "The SourceCharacter immediately following a NumericLiteral must not be an IdentifierStart or
    // DecimalDigit."
    if let byte = peek(), ASCII.isDecimalDigit(byte) || isAtIdentifierStart() {
      throw error(.identifierAfterNumericLiteral)
    }
    return literal
  }

  private mutating func scanNumericLiteralBody() throws(JSLexicalError) -> JSNumericLiteral {
    guard peek() == ASCII.zero, let next = peek(1) else { return try scanDecimalLiteral() }
    if let notation = Self.notation(forPrefix: next) {
      offset += 2
      return try scanNonDecimalIntegerLiteral(notation: notation)
    }
    if ASCII.isDecimalDigit(next) {
      return try scanLegacyLiteral()
    }
    if next == ASCII.underscore {
      // `DecimalIntegerLiteral` is `0` or starts with a `NonZeroDigit`: no separator after a lone zero.
      offset += 1
      throw error(.misplacedNumericSeparator)
    }
    return try scanDecimalLiteral()
  }

  /// The notation that `0` followed by `byte` introduces, if any.
  private static func notation(forPrefix byte: UInt8) -> JSNumericLiteral.Notation? {
    switch byte {
    case UInt8(ascii: "b"), UInt8(ascii: "B"): .binary
    case UInt8(ascii: "o"), UInt8(ascii: "O"): .octal
    case UInt8(ascii: "x"), UInt8(ascii: "X"): .hexadecimal
    default: nil
    }
  }

  /// Scans a `DecimalLiteral` or `DecimalBigIntegerLiteral`.
  ///
  /// For a `NonOctalDecimalIntegerLiteral` the caller has consumed the integer part, which began at
  /// `integerStart`, and this scans the optional fraction and exponent.
  private mutating func scanDecimalLiteral(
    notation: JSNumericLiteral.Notation = .decimal,
    integerStart: Int? = nil
  ) throws(JSLexicalError) -> JSNumericLiteral {
    let start = integerStart ?? offset
    if let byte = peek(), ASCII.isDecimalDigit(byte) {
      try scanDigits(radix: 10)
    }
    if peek() == ASCII.lowercaseN && notation == .decimal && offset > start {
      let digits = digits(from: start)
      offset += 1
      return JSNumericLiteral(notation: .decimal, value: .bigInt(digits: digits))
    }
    if peek() == ASCII.dot {
      offset += 1
      if let byte = peek(), ASCII.isDecimalDigit(byte) {
        try scanDigits(radix: 10)
      }
    }
    try scanExponentPart()
    let value = Double(digits(from: start)) ?? .nan
    return JSNumericLiteral(notation: notation, value: .number(value))
  }

  /// Scans an `ExponentPart` if one is at `offset`.
  private mutating func scanExponentPart() throws(JSLexicalError) {
    guard peek() == ASCII.lowercaseE || peek() == UInt8(ascii: "E") else { return }
    offset += 1
    if peek() == ASCII.plus || peek() == ASCII.minus {
      offset += 1
    }
    try scanDigits(radix: 10)
  }

  /// Scans the digits of a `NonDecimalIntegerLiteral` and its optional `BigIntLiteralSuffix`.
  private mutating func scanNonDecimalIntegerLiteral(
    notation: JSNumericLiteral.Notation
  ) throws(JSLexicalError) -> JSNumericLiteral {
    let start = offset
    try scanDigits(radix: notation.radix)
    let digits = digits(from: start)
    if peek() == ASCII.lowercaseN {
      offset += 1
      return JSNumericLiteral(notation: notation, value: .bigInt(digits: digits))
    }
    let value = Self.value(ofDigits: digits, bitsPerDigit: notation.radix.trailingZeroBitCount)
    return JSNumericLiteral(notation: notation, value: .number(value))
  }

  /// Scans a literal that starts with `0` and another digit: a `LegacyOctalIntegerLiteral` if every
  /// digit is octal, otherwise a `NonOctalDecimalIntegerLiteral` with its optional fraction and exponent.
  private mutating func scanLegacyLiteral() throws(JSLexicalError) -> JSNumericLiteral {
    let start = offset
    var isOctal = true
    while let byte = peek(), ASCII.isDecimalDigit(byte) {
      isOctal = isOctal && byte <= ASCII.seven
      offset += 1
    }
    guard peek() != ASCII.underscore else { throw error(.misplacedNumericSeparator) }
    guard isOctal else {
      return try scanDecimalLiteral(notation: .nonOctalDecimal, integerStart: start)
    }
    let value = Self.value(ofDigits: digits(from: start), bitsPerDigit: 3)
    return JSNumericLiteral(notation: .legacyOctal, value: .number(value))
  }

  /// Scans one or more digits of `radix`, with single `NumericLiteralSeparator`s between digits.
  private mutating func scanDigits(radix: Int) throws(JSLexicalError) {
    guard Self.isDigit(peek(), radix: radix) else { throw error(.missingDigits) }
    while let byte = peek() {
      if Self.isDigit(byte, radix: radix) {
        offset += 1
      } else if byte == ASCII.underscore {
        guard Self.isDigit(peek(1), radix: radix) else { throw error(.misplacedNumericSeparator) }
        offset += 1
      } else {
        return
      }
    }
  }

  private static func isDigit(_ byte: UInt8?, radix: Int) -> Bool {
    guard let byte, let value = ASCII.hexadecimalDigitValue(byte) else { return false }
    return value < radix
  }

  /// The source text from `start` to `offset` without numeric separators.
  private func digits(from start: Int) -> String {
    String(validating: source[start..<offset].filter { $0 != ASCII.underscore }, as: UTF8.self)
      ?? ""
  }

  /// The Number value of digits in a power-of-two radix: the mathematical value, rounded to the nearest
  /// double, ties to even, however many digits there are.
  private static func value(ofDigits digits: String, bitsPerDigit: Int) -> Double {
    // Keep the first 64 significant bits, count the rest, and remember whether any of the rest is set.
    var significand: UInt64 = 0
    var droppedBitCount = 0
    var isAnyDroppedBitSet = false
    for byte in digits.utf8 {
      let digit = UInt64(ASCII.hexadecimalDigitValue(byte) ?? 0)
      for bitIndex in (0..<bitsPerDigit).reversed() {
        let bit = digit >> UInt64(bitIndex) & 1
        if significand >> 63 == 0 {
          significand = significand << 1 | bit
        } else {
          droppedBitCount += 1
          isAnyDroppedBitSet = isAnyDroppedBitSet || bit == 1
        }
      }
    }
    // A set bit below the rounding position turns what would look like a tie into "above half".
    if isAnyDroppedBitSet {
      significand |= 1
    }
    return Double(sign: .plus, exponent: droppedBitCount, significand: Double(significand))
  }
}
