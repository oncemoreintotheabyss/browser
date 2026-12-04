extension CSSTokenizer {
  /// "Check if three code points would start an ident sequence"
  /// (section 4.3.9).
  static func wouldStartIdentSequence(
    _ first: Unicode.Scalar?,
    _ second: Unicode.Scalar?,
    _ third: Unicode.Scalar?
  ) -> Bool {
    switch first {
    case "-": second.isIdentStart || second == "-" || isValidEscape(second, third)
    case "\\": isValidEscape(first, second)
    default: first.isIdentStart
    }
  }

  /// Whether the next three input code points would start an ident sequence.
  var nextWouldStartIdentSequence: Bool {
    Self.wouldStartIdentSequence(input.peek(), input.peekSecond(), input.peekThird())
  }

  /// Whether a byte is an ASCII ident code point: a letter, a digit, `-`, or
  /// `_`.
  private static func isASCIIIdentByte(_ byte: UInt8) -> Bool {
    switch byte {
    case 0x30...0x39, 0x41...0x5A, 0x61...0x7A, 0x2D, 0x5F: true
    default: false
    }
  }

  /// "Consume an ident sequence" (section 4.3.12).
  ///
  /// This does not check that the input starts an ident sequence; the caller
  /// does when it matters.
  mutating func consumeIdentSequence() -> String {
    // Nearly every name is ASCII letters, digits, `-`, and `_` with no
    // escapes. Such a name is its own source text.
    let start = input.offset
    input.consumeBytes(while: Self.isASCIIIdentByte)
    let asciiName = input.text(in: start..<input.offset)
    guard let byte = input.peekByte(), byte == 0x5C || byte == 0x00 || byte >= 0x80 else {
      return asciiName
    }

    // A `\`, a non-ASCII code point, or U+0000 (which reads as U+FFFD, an
    // ident code point) may continue the name.
    var result = asciiName.unicodeScalars
    while let scalar = input.peek() {
      if scalar.isIdent {
        input.consume()
        result.append(scalar)
      } else if Self.isValidEscape(scalar, input.peekSecond()) {
        input.consume()
        result.append(consumeEscapedCodePoint())
      } else {
        break
      }
    }
    return String(result)
  }
}
