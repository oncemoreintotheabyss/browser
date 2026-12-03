extension CSSTokenizer {
  /// "Consume a url token" (section 4.3.6).
  ///
  /// The `url(` has been consumed already, and the value is not quoted.
  mutating func consumeURLToken() -> CSSToken.Kind {
    var value = String.UnicodeScalarView()
    consumeWhitespace()

    while let scalar = input.consume() {
      switch scalar {
      case ")":
        return .url(String(value))
      case " ", "\n", "\t":
        consumeWhitespace()
        guard input.peek() == ")" || input.peek() == nil else { return consumeBadURL() }
        input.consume()
        return .url(String(value))
      case "\"", "'", "(":
        return consumeBadURL()
      case "\\":
        guard Self.isValidEscape(scalar, input.peek()) else { return consumeBadURL() }
        value.append(consumeEscapedCodePoint())
      default:
        guard !scalar.isNonPrintable else { return consumeBadURL() }
        value.append(scalar)
      }
    }
    return .url(String(value))
  }

  /// "Consume the remnants of a bad url" (section 4.3.15), then the token
  /// that results.
  private mutating func consumeBadURL() -> CSSToken.Kind {
    while let scalar = input.consume(), scalar != ")" {
      if Self.isValidEscape(scalar, input.peek()) {
        // An escaped `)` does not end the bad url.
        _ = consumeEscapedCodePoint()
      }
    }
    return .badURL
  }
}
