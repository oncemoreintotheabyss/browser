/// Spec: `EscapeSequence`, `LineContinuation`, `TemplateEscapeSequence`, `NotEscapeSequence`, and
/// Annex B's `LegacyOctalEscapeSequence` and `NonOctalDecimalEscapeSequence`.
extension JSLexer {
  /// What a `\` in a string literal or template turned out to be.
  enum EscapeOutcome {
    /// A `LegacyOctalEscapeSequence` or `NonOctalDecimalEscapeSequence`. Only in string literals.
    case legacyOctal

    /// Not an escape sequence: malformed `\x` or `\u`, or, in a template, an octal-looking escape.
    /// Nothing was appended and `offset` is just past the `\`.
    case notEscapeSequence

    /// An escape sequence or a line continuation.
    case valid
  }

  /// Scans what follows the `\` at `offset` and appends the code units it denotes to `codeUnits`.
  mutating func scanEscapeSequence(
    into codeUnits: inout [UInt16],
    isInTemplate: Bool
  ) -> EscapeOutcome {
    offset += 1
    let escapeStart = offset
    // At the end of the source the caller reports the unterminated literal.
    guard let byte = peek() else { return .valid }
    if consumeLineTerminatorSequence() { return .valid }
    if let codeUnit = Self.singleEscapeCharacterValue(byte) {
      offset += 1
      codeUnits.append(codeUnit)
      return .valid
    }
    switch byte {
    case ASCII.zero...ASCII.nine:
      return scanDigitEscapeSequence(into: &codeUnits, isInTemplate: isInTemplate)
    case ASCII.lowercaseX, ASCII.lowercaseU:
      guard let value = scanHexadecimalOrUnicodeEscapeSequence() else {
        offset = escapeStart
        return .notEscapeSequence
      }
      Self.append(codePoint: value, to: &codeUnits)
    default:
      // `NonEscapeCharacter`: the character stands for itself.
      appendSourceCharacter(to: &codeUnits)
    }
    return .valid
  }

  /// Consumes the code point at `offset` and appends it to `codeUnits` as UTF-16.
  mutating func appendSourceCharacter(to codeUnits: inout [UInt16]) {
    guard let (codePoint, length) = peekCodePoint() else { return }
    // <LS> and <PS> may appear in string literals and templates, and still end a line.
    if !consumeLineTerminatorSequence() {
      offset += length
    }
    Self.append(codePoint: codePoint, to: &codeUnits)
  }

  /// Appends a code point, which may be a lone surrogate, as one or two UTF-16 code units.
  static func append(codePoint: UInt32, to codeUnits: inout [UInt16]) {
    if codePoint < 0x10000 {
      codeUnits.append(UInt16(codePoint))
    } else {
      codeUnits.append(UInt16(0xD800 + (codePoint - 0x10000) >> 10))
      codeUnits.append(UInt16(0xDC00 + (codePoint - 0x10000) & 0x3FF))
    }
  }

  /// The code unit a `SingleEscapeCharacter` denotes, or `nil` if `byte` is not one.
  private static func singleEscapeCharacterValue(_ byte: UInt8) -> UInt16? {
    switch byte {
    case ASCII.singleQuote, ASCII.doubleQuote, ASCII.backslash: UInt16(byte)
    case UInt8(ascii: "b"): 0x08
    case UInt8(ascii: "f"): 0x0C
    case UInt8(ascii: "n"): 0x0A
    case UInt8(ascii: "r"): 0x0D
    case UInt8(ascii: "t"): 0x09
    case UInt8(ascii: "v"): 0x0B
    default: nil
    }
  }

  /// Scans `x HexDigit HexDigit` or a `UnicodeEscapeSequence` at `offset`, which is at the `x` or `u`.
  private mutating func scanHexadecimalOrUnicodeEscapeSequence() -> UInt32? {
    guard peek() == ASCII.lowercaseX else { return scanUnicodeEscapeSequence() }
    offset += 1
    return scanHexadecimalDigits(count: 2)
  }

  /// Scans an escape that starts with a decimal digit at `offset`.
  private mutating func scanDigitEscapeSequence(
    into codeUnits: inout [UInt16],
    isInTemplate: Bool
  ) -> EscapeOutcome {
    let first = source[offset]
    let isFollowedByDigit = peek(1).map(ASCII.isDecimalDigit) ?? false
    if first == ASCII.zero && !isFollowedByDigit {
      // `\0` is <NUL>.
      offset += 1
      codeUnits.append(0)
      return .valid
    }
    // A template has no octal escapes: `\1` and `\01` are `NotEscapeSequence`.
    guard !isInTemplate else { return .notEscapeSequence }
    if first > ASCII.seven {
      // `NonOctalDecimalEscapeSequence`: `\8` is "8" and `\9` is "9".
      offset += 1
      codeUnits.append(UInt16(first))
    } else {
      codeUnits.append(scanLegacyOctalEscapeSequence())
    }
    return .legacyOctal
  }

  /// Scans the digits of a `LegacyOctalEscapeSequence`: up to three octal digits, value at most 0o377.
  private mutating func scanLegacyOctalEscapeSequence() -> UInt16 {
    let maximumDigitCount = source[offset] <= UInt8(ascii: "3") ? 3 : 2
    var value: UInt16 = 0
    for _ in 0..<maximumDigitCount {
      guard let byte = peek(), byte >= ASCII.zero, byte <= ASCII.seven else { break }
      value = value * 8 + UInt16(byte - ASCII.zero)
      offset += 1
    }
    return value
  }
}
