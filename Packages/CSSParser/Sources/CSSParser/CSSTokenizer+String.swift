extension CSSTokenizer {
  /// "Consume a string token" (section 4.3.5).
  ///
  /// The next input code point is the opening quote, which is also the
  /// ending code point.
  mutating func consumeStringToken() -> CSSToken.Kind {
    let endingCodePoint = input.consume()

    // Most strings have no escapes and nothing for preprocessing to change.
    // Such a string is its own source text. Bytes of non-ASCII code points
    // are part of the run: every one of them is copied to the value as is.
    let start = input.offset
    let endingByte = UInt8(ascii: endingCodePoint ?? "\"")
    input.consumeBytes { byte in
      switch byte {
      case endingByte, 0x5C, 0x0A, 0x0C, 0x0D, 0x00: false
      default: true
      }
    }
    var value = input.text(in: start..<input.offset).unicodeScalars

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
