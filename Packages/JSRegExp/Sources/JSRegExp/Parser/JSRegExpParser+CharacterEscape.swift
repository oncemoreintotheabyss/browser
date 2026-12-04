/// CharacterEscape (22.2.1, and B.1.2 without [UnicodeMode]) and its CharacterValue (22.2.1.7,
/// B.1.2.4).
extension JSRegExpParser {
  /// A CharacterEscape after the `\`, as its character value. Returns nil, reading nothing, if the
  /// text there is not one; the caller decides whether that is an error.
  ///
  /// - Parameter isClassEscape: inside a class, where without [UnicodeMode] `\c` may also take a
  ///   digit or `_` (ClassControlLetter), and with it `\-` is allowed.
  /// - Throws: a `JSRegExpSyntaxError` with [UnicodeMode] for an escape that starts like a hex or
  ///   Unicode escape but is not one, or for `\0` followed by a digit.
  mutating func parseCharacterEscape(isClassEscape: Bool = false) throws(JSRegExpSyntaxError)
    -> UInt32?
  {
    guard let character = peekASCII() else { return parseIdentityEscape(isClassEscape: false) }
    if let value = controlEscapeValue(character) {
      position += 1
      return value
    }
    switch character {
    case "c": return parseControlLetter(isClassEscape: isClassEscape)
    case "0" where !(peek(1).map(isDecimalDigit) ?? false):
      position += 1
      return 0
    case "0"..."7" where !isUnicodeMode: return parseLegacyOctalEscape()
    case "x", "u": return try parseHexOrUnicodeEscape()
    default: return parseIdentityEscape(isClassEscape: isClassEscape)
    }
  }

  /// ControlEscape (Table 63).
  private func controlEscapeValue(_ character: Unicode.Scalar) -> UInt32? {
    switch character {
    case "f": 0x0C
    case "n": 0x0A
    case "r": 0x0D
    case "t": 0x09
    case "v": 0x0B
    default: nil
    }
  }

  /// `c` AsciiLetter, or in a class without [UnicodeMode] `c` ClassControlLetter: the code point
  /// modulo 32.
  private mutating func parseControlLetter(isClassEscape: Bool) -> UInt32? {
    guard let letter = peek(1) else { return nil }
    let isLetter = (0x41...0x5A).contains(letter) || (0x61...0x7A).contains(letter)
    let isClassControlLetter =
      isClassEscape && !isUnicodeMode && (isDecimalDigit(letter) || letter == 0x5F)
    guard isLetter || isClassControlLetter else { return nil }
    position += 2
    return letter % 32
  }

  /// LegacyOctalEscapeSequence (12.9.4): up to three octal digits with a value below 256.
  private mutating func parseLegacyOctalEscape() -> UInt32 {
    var value = advance() - 0x30
    let maximumDigits = value < 4 ? 3 : 2
    var digits = 1
    while digits < maximumDigits, let digit = peek(), (0x30...0x37).contains(digit) {
      value = value * 8 + (digit - 0x30)
      position += 1
      digits += 1
    }
    return value
  }

  /// `x` HexEscapeSequence or `u` RegExpUnicodeEscapeSequence. Without [UnicodeMode] a malformed
  /// one is an identity escape of the `x` or `u`.
  private mutating func parseHexOrUnicodeEscape() throws(JSRegExpSyntaxError) -> UInt32? {
    let start = position
    let isHex = advance() == 0x78
    let value =
      isHex ? parseHexDigits(count: 2) : parseUnicodeEscape(isUnicodeMode: isUnicodeMode)
    if let value { return value }
    guard !isUnicodeMode else {
      throw error(isHex ? "Invalid hexadecimal escape" : "Invalid Unicode escape", at: start)
    }
    position = start
    return advance()
  }

  /// IdentityEscape. With [UnicodeMode] only a SyntaxCharacter or `/` (and in a class `-`, by
  /// ClassEscape); without it any character but `c`, and but `k` with [NamedCaptureGroups].
  private mutating func parseIdentityEscape(isClassEscape: Bool) -> UInt32? {
    guard let character = peek() else { return nil }
    let isAllowed: Bool
    if isUnicodeMode {
      isAllowed =
        isSyntaxCharacter(character) || character == 0x2F || (isClassEscape && character == 0x2D)
    } else {
      isAllowed = character != 0x63 && !(hasNamedCaptureGroups && character == 0x6B)
    }
    guard isAllowed else { return nil }
    position += 1
    return character
  }

  /// SyntaxCharacter: one of `^ $ \ . * + ? ( ) [ ] { } |`.
  func isSyntaxCharacter(_ character: UInt32) -> Bool {
    Array("^$\\.*+?()[]{}|".unicodeScalars).contains { $0.value == character }
  }

  func isDecimalDigit(_ character: UInt32) -> Bool {
    (0x30...0x39).contains(character)
  }
}
