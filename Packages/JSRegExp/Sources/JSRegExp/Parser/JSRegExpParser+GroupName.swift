import ICU

/// GroupName and RegExpIdentifierName (22.2.1), with their early errors (22.2.1.1) and
/// CapturingGroupName (22.2.1.10).
extension JSRegExpParser {
  /// RegExpIdentifierName `>`, after the `<`. Returns the name with its escapes resolved.
  mutating func parseGroupName() throws(JSRegExpSyntaxError) -> String {
    let start = position
    var name = String.UnicodeScalarView()
    while !consume(">") {
      guard position < characters.count else { throw error("Unterminated group name", at: start) }
      let characterStart = position
      let value = try parseIdentifierCodePoint()
      let isValid =
        name.isEmpty ? Self.isIdentifierStart(value) : Self.isIdentifierPart(value)
      guard isValid, let scalar = Unicode.Scalar(value) else {
        throw error("Invalid character in group name", at: characterStart)
      }
      name.append(scalar)
    }
    guard !name.isEmpty else { throw error("Empty group name", at: start) }
    return String(name)
  }

  /// RegExpIdentifierCodePoint: one character, a `\u` escape (always with [+UnicodeMode]), or
  /// without [UnicodeMode] a surrogate pair written as two code units.
  private mutating func parseIdentifierCodePoint() throws(JSRegExpSyntaxError) -> UInt32 {
    if consume("\\") {
      guard consume("u"), let value = parseUnicodeEscape(isUnicodeMode: true) else {
        throw error("Invalid escape in group name")
      }
      return value
    }
    let value = advance()
    guard !isUnicodeMode, (0xD800...0xDBFF).contains(value), let trail = peek(),
      (0xDC00...0xDFFF).contains(trail)
    else { return value }
    position += 1
    return 0x10000 + ((value - 0xD800) << 10) + (trail - 0xDC00)
  }

  /// IdentifierStartChar: ID_Start, `$`, or `_`.
  static func isIdentifierStart(_ value: UInt32) -> Bool {
    value == 0x24 || value == 0x5F || u_hasBinaryProperty(UChar32(value), UCHAR_ID_START) != 0
  }

  /// IdentifierPartChar: ID_Continue, `$`, ZWNJ, or ZWJ.
  static func isIdentifierPart(_ value: UInt32) -> Bool {
    value == 0x24 || value == 0x200C || value == 0x200D
      || u_hasBinaryProperty(UChar32(value), UCHAR_ID_CONTINUE) != 0
  }
}
