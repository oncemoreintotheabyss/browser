extension CSSTokenizer {
  /// "Check if three code points would start a unicode-range"
  /// (section 4.3.11).
  static func wouldStartUnicodeRange(
    _ first: Unicode.Scalar?,
    _ second: Unicode.Scalar?,
    _ third: Unicode.Scalar?
  ) -> Bool {
    (first == "u" || first == "U") && second == "+" && (third == "?" || third.isHexDigit)
  }

  /// Whether the next three input code points would start a unicode-range.
  var nextWouldStartUnicodeRange: Bool {
    Self.wouldStartUnicodeRange(input.peek(), input.peekSecond(), input.peekThird())
  }

  /// "Consume a unicode-range token" (section 4.3.14).
  ///
  /// This does not check that the input starts a unicode-range; the caller
  /// does.
  mutating func consumeUnicodeRangeToken() -> CSSToken.Kind {
    // The `u` and the `+`.
    input.consume()
    input.consume()

    // The first segment: up to six hex digits, then question marks to fill
    // it up to six. A question mark stands for 0 in the start of the range
    // and for F in its end.
    var start = consumeHexDigits()
    var end = start.number
    var length = start.count
    while length < 6, input.peek() == "?" {
      input.consume()
      start.number *= 16
      end = end * 16 + 15
      length += 1
    }
    if length > start.count {
      return .unicodeRange(start: start.number, end: end)
    }

    if input.peek() == "-", input.peekSecond().isHexDigit {
      input.consume()
      end = consumeHexDigits().number
    }
    return .unicodeRange(start: start.number, end: end)
  }

  /// Consumes as many hex digits as possible, but no more than six.
  private mutating func consumeHexDigits() -> (number: UInt32, count: Int) {
    var number: UInt32 = 0
    var count = 0
    while count < 6, let digit = input.peek()?.hexDigitValue {
      input.consume()
      number = number * 16 + digit
      count += 1
    }
    return (number, count)
  }
}
