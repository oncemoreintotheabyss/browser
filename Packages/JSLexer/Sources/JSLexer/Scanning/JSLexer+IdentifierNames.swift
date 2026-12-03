/// Spec: "Names and Keywords".
extension JSLexer {
  /// Scans an `IdentifierName` at `offset`.
  mutating func scanIdentifierName() throws(JSLexicalError) -> JSIdentifierName {
    let start = offset
    while let byte = peek(), ASCII.isIdentifierPart(byte) {
      offset += 1
    }
    // Most names are plain ASCII and end at an ASCII code unit that is not part of a name.
    guard let next = peek(), next >= 0x80 || next == ASCII.backslash else {
      return JSIdentifierName(name: text(from: start, to: offset))
    }
    return try scanIdentifierNameSlowly(from: start)
  }

  /// Scans a `PrivateIdentifier` at `offset`, which is at its `#`.
  mutating func scanPrivateIdentifier() throws(JSLexicalError) -> JSIdentifierName {
    let start = position
    offset += 1
    guard isAtIdentifierStart() else {
      throw JSLexicalError(kind: .unexpectedCharacter, position: start)
    }
    return try scanIdentifierName()
  }

  /// Whether an `IdentifierPartChar` is at `offset`. Used after numeric literals and for regular expression flags.
  func identifierPartCharLength() -> Int? {
    guard let (scalar, length) = peekScalar(), Self.isIdentifierPart(scalar) else { return nil }
    return length
  }

  /// Whether an `IdentifierStart` is at `offset`: an `IdentifierStartChar` or the `\` of an escape.
  func isAtIdentifierStart() -> Bool {
    guard let (scalar, _) = peekScalar() else { return false }
    return scalar == "\\" || Self.isIdentifierStart(scalar)
  }

  /// Scans a name that has an escape or a non-ASCII code point in it, code point by code point.
  private mutating func scanIdentifierNameSlowly(
    from start: Int
  ) throws(JSLexicalError) -> JSIdentifierName {
    var name = String.UnicodeScalarView()
    for index in start..<offset {
      name.append(Unicode.Scalar(source[index]))
    }
    var containsEscape = false
    while let (scalar, length) = peekScalar() {
      if scalar == "\\" {
        name.append(try scanIdentifierEscape(isStart: name.isEmpty))
        containsEscape = true
      } else if name.isEmpty ? Self.isIdentifierStart(scalar) : Self.isIdentifierPart(scalar) {
        name.append(scalar)
        offset += length
      } else {
        break
      }
    }
    guard !name.isEmpty else { throw error(.unexpectedCharacter) }
    return JSIdentifierName(name: String(name), containsEscape: containsEscape)
  }

  /// Scans `\ UnicodeEscapeSequence` at `offset` and checks that the code point may appear in a name.
  private mutating func scanIdentifierEscape(
    isStart: Bool
  ) throws(JSLexicalError) -> Unicode.Scalar {
    let start = position
    offset += 1
    guard peek() == ASCII.lowercaseU, let value = scanUnicodeEscapeSequence(),
      let scalar = Unicode.Scalar(value),
      isStart ? Self.isIdentifierStart(scalar) : Self.isIdentifierPart(scalar)
    else {
      throw JSLexicalError(kind: .invalidIdentifierEscape, position: start)
    }
    return scalar
  }

  /// `IdentifierStartChar`: `UnicodeIDStart`, `$`, or `_`.
  static func isIdentifierStart(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.isASCII { return ASCII.isIdentifierStart(UInt8(scalar.value)) }
    return scalar.properties.isIDStart
  }

  /// `IdentifierPartChar`: `UnicodeIDContinue`, `$`, `<ZWNJ>`, or `<ZWJ>`.
  static func isIdentifierPart(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.isASCII { return ASCII.isIdentifierPart(UInt8(scalar.value)) }
    return scalar.properties.isIDContinue || scalar == "\u{200C}" || scalar == "\u{200D}"
  }
}
