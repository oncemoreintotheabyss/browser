extension CSSTokenizer {
  /// "Check if two code points are a valid escape" (section 4.3.8).
  static func isValidEscape(_ first: Unicode.Scalar?, _ second: Unicode.Scalar?) -> Bool {
    first == "\\" && !second.isNewline
  }

  /// "Consume an escaped code point" (section 4.3.7).
  ///
  /// The `\` has been consumed already, and the next input code point has
  /// been checked to make a valid escape with it.
  mutating func consumeEscapedCodePoint() -> Unicode.Scalar {
    guard let scalar = input.consume() else {
      recordParseError(.endOfFileInEscape)
      return "\u{FFFD}"
    }
    guard var number = scalar.hexDigitValue else { return scalar }

    var digitCount = 1
    while digitCount < 6, let digit = input.peek()?.hexDigitValue {
      input.consume()
      number = number * 16 + digit
      digitCount += 1
    }
    if input.peek().isWhitespace {
      input.consume()
    }

    // `Unicode.Scalar.init` refuses surrogates and numbers past U+10FFFF.
    guard number != 0, let escaped = Unicode.Scalar(number) else { return "\u{FFFD}" }
    return escaped
  }
}
