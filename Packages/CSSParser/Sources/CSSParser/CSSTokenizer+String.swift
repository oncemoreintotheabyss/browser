extension CSSTokenizer {
  /// "Consume a string token" (section 4.3.5).
  ///
  /// The next input code point is the opening quote, which is also the
  /// ending code point.
  mutating func consumeStringToken() -> CSSToken.Kind {
    let endingCodePoint = input.consume()
    var value = String.UnicodeScalarView()

    while true {
      guard let scalar = input.peek() else {
        recordParseError(.endOfFileInString)
        break
      }
      if scalar.isNewline {
        // The newline is left for the next token.
        recordParseError(.newlineInString)
        return .badString
      }
      input.consume()
      if scalar == endingCodePoint {
        break
      }
      if scalar != "\\" {
        value.append(scalar)
      } else if input.peek().isNewline {
        // An escaped newline continues the string on the next line.
        input.consume()
      } else if input.peek() != nil {
        value.append(consumeEscapedCodePoint())
      }
    }
    return .string(String(value))
  }
}
