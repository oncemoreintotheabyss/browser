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
    while let scalar = input.consume() {
      if scalar == "*", input.peek() == "/" {
        input.consume()
        return
      }
    }
    recordParseError(.endOfFileInComment)
  }
}
