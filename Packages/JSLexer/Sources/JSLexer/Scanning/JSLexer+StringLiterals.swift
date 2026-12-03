/// Spec: "String Literals".
extension JSLexer {
  /// Scans a `StringLiteral` at `offset`, which is at its opening quote.
  mutating func scanStringLiteral() throws(JSLexicalError) -> JSStringLiteral {
    let start = position
    let quote = source[offset]
    offset += 1
    var literal = JSStringLiteral(value: [])
    while let byte = peek() {
      switch byte {
      case quote:
        offset += 1
        return literal
      case ASCII.backslash:
        try scanEscape(into: &literal)
      case ASCII.lineFeed, ASCII.carriageReturn:
        throw JSLexicalError(kind: .unterminatedString, position: start)
      case 0x80...:
        appendSourceCharacter(to: &literal.value)
      default:
        literal.value.append(UInt16(byte))
        offset += 1
      }
    }
    throw JSLexicalError(kind: .unterminatedString, position: start)
  }

  /// Scans the escape sequence or line continuation at `offset`, which is at a `\`.
  private mutating func scanEscape(into literal: inout JSStringLiteral) throws(JSLexicalError) {
    let start = position
    literal.containsEscape = true
    switch scanEscapeSequence(into: &literal.value, isInTemplate: false) {
    case .legacyOctal:
      literal.containsLegacyOctalEscape = true
    case .notEscapeSequence:
      throw JSLexicalError(kind: .invalidEscapeSequence, position: start)
    case .valid:
      break
    }
  }
}
