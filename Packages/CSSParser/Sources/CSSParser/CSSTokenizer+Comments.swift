extension CSSTokenizer {
  /// "Consume comments" (section 4.3.2).
  mutating func consumeComments() {
    while input.peek() == "/", input.peekSecond() == "*" {
      input.consume()
      input.consume()
      consumeRestOfComment()
    }
  }

  /// Consumes up to and including the `*/` that ends a comment, or up to the
  /// end of the input.
  private mutating func consumeRestOfComment() {
    // Nothing in a comment needs decoding or preprocessing, so this looks
    // at bytes only.
    while true {
      input.consumeBytes { $0 != 0x2A }
      guard input.peekByte() != nil else { break }
      input.consume()
      if input.peekByte() == 0x2F {
        input.consume()
        return
      }
    }
    recordParseError(.endOfFileInComment)
  }
}
