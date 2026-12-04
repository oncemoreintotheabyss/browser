extension CSSTokenizer {
  /// "Check if three code points would start a number" (section 4.3.10).
  static func wouldStartNumber(
    _ first: Unicode.Scalar?,
    _ second: Unicode.Scalar?,
    _ third: Unicode.Scalar?
  ) -> Bool {
    switch first {
    case "+", "-": second.isDigit || (second == "." && third.isDigit)
    case ".": second.isDigit
    default: first.isDigit
    }
  }

  /// "Consume a numeric token" (section 4.3.3).
  mutating func consumeNumericToken() -> CSSToken.Kind {
    let number = consumeNumber()
    if nextWouldStartIdentSequence {
      return .dimension(number, unit: consumeIdentSequence())
    }
    if input.peek() == "%" {
      input.consume()
      return .percentage(number)
    }
    return .number(number)
  }

  /// The token for a `+` or a `.`: a numeric token when it starts a number,
  /// or a delimiter.
  mutating func consumeNumericTokenOrDelimiter(_ scalar: Unicode.Scalar) -> CSSToken.Kind {
    if Self.wouldStartNumber(scalar, input.peekSecond(), input.peekThird()) {
      return consumeNumericToken()
    }
    input.consume()
    return .delimiter(scalar)
  }

  /// "Consume a number" (section 4.3.13).
  ///
  /// This does not check that the input starts a number; the caller does.
  private mutating func consumeNumber() -> CSSNumericValue {
    // The specification keeps a number part and an exponent part and
    // combines them arithmetically. The text of a number in the source is
    // already its representation, so parsing that text at once gives the
    // correctly rounded value instead of accumulating error.
    let start = input.offset
    var isInteger = true
    var sign: CSSNumericValue.Sign?

    if let scalar = input.peek(), scalar == "+" || scalar == "-" {
      input.consume()
      sign = scalar == "+" ? .plus : .minus
    }
    consumeDigits()

    if input.peek() == ".", input.peekSecond().isDigit {
      input.consume()
      consumeDigits()
      isInteger = false
    }

    if let exponentLength = exponentIndicatorLength() {
      for _ in 0..<exponentLength {
        input.consume()
      }
      consumeDigits()
      isInteger = false
    }

    let representation = input.text(in: start..<input.offset)
    return CSSNumericValue(value: Double(representation) ?? 0, isInteger: isInteger, sign: sign)
  }

  /// When the next input code points are an `e` or `E`, optionally a sign,
  /// and then a digit, the number of code points before that digit.
  private func exponentIndicatorLength() -> Int? {
    guard input.peek() == "e" || input.peek() == "E" else { return nil }
    let second = input.peekSecond()
    if second.isDigit { return 1 }
    if second == "+" || second == "-", input.peekThird().isDigit { return 2 }
    return nil
  }

  private mutating func consumeDigits() {
    input.consumeBytes { $0 >= 0x30 && $0 <= 0x39 }
  }
}
