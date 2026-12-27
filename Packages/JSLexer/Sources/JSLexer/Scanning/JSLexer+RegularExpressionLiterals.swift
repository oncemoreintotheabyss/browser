/// Spec: "Regular Expression Literals".
extension JSLexer {
  /// Scans a `RegularExpressionLiteral` at `offset`, which is at its opening `/`.
  ///
  /// The body cannot start with `*` or `/` here: the lexer has already taken those as comments.
  mutating func scanRegularExpression() throws(JSLexicalError) -> JSRegularExpressionLiteral {
    let start = position
    offset += 1
    let bodyStart = offset
    var isInClass = false
    while let byte = peek(), lineTerminatorSequenceLength() == nil {
      switch byte {
      case ASCII.slash where !isInClass:
        let body = codeUnits(from: bodyStart, to: offset)
        offset += 1
        return JSRegularExpressionLiteral(body: body, flags: scanRegularExpressionFlags())
      case ASCII.backslash:
        // `RegularExpressionBackslashSequence`: the next code point is taken whatever it is,
        // unless it is a line terminator.
        offset += 1
        guard peek() != nil, lineTerminatorSequenceLength() == nil else {
          throw JSLexicalError(kind: .unterminatedRegularExpression, position: start)
        }
      case ASCII.leftBracket:
        isInClass = true
      case ASCII.rightBracket:
        isInClass = false
      default:
        break
      }
      offset += 1
    }
    throw JSLexicalError(kind: .unterminatedRegularExpression, position: start)
  }

  /// Scans `RegularExpressionFlags`: any run of `IdentifierPartChar`. Escapes are not flags.
  private mutating func scanRegularExpressionFlags() -> String {
    let start = offset
    while let length = identifierPartCharLength() {
      offset += length
    }
    return text(from: start, to: offset)
  }
}
