extension CSSTokenizer {
  /// "Consume a url token" (section 4.3.6).
  ///
  /// The `url(` has been consumed already, and the value is not quoted.
  mutating func consumeURLToken() -> CSSToken.Kind {
    var value = String.UnicodeScalarView()
    consumeWhitespace()

    while let scalar = input.peek() {
      switch scalar {
      case ")":
        input.consume()
        return .url(String(value))
      case " ", "\n", "\t":
        consumeWhitespace()
        // Only the `)` or the end of the input may follow the whitespace.
        // The specification does not call anything else a parse error.
        guard input.peek() == ")" || input.peek() == nil else { return consumeBadURL(error: nil) }
      case "\"", "'", "(":
        return consumeBadURL(error: .unexpectedCodePointInURL)
      case "\\":
        guard Self.isValidEscape(scalar, input.peekSecond()) else {
          return consumeBadURL(error: .invalidEscape)
        }
        input.consume()
        value.append(consumeEscapedCodePoint())
      default:
        guard !scalar.isNonPrintable else {
          return consumeBadURL(error: .unexpectedCodePointInURL)
        }
        input.consume()
        value.append(scalar)
      }
    }
    recordParseError(.endOfFileInURL)
    return .url(String(value))
  }

  /// Records `error` at the next input code point, the one that made the url
  /// bad, then does "consume the remnants of a bad url" (section 4.3.15).
  private mutating func consumeBadURL(error: CSSParseError.Kind?) -> CSSToken.Kind {
    if let error {
      recordParseError(error)
    }
    while let scalar = input.consume(), scalar != ")" {
      if Self.isValidEscape(scalar, input.peek()) {
        // An escaped `)` does not end the bad url.
        _ = consumeEscapedCodePoint()
      }
    }
    return .badURL
  }
}
