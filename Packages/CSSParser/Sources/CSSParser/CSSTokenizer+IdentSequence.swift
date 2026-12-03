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

  /// "Consume an ident sequence" (section 4.3.12).
  ///
  /// This does not check that the input starts an ident sequence; the caller
  /// does when it matters.
  mutating func consumeIdentSequence() -> String {
    var result = String.UnicodeScalarView()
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
