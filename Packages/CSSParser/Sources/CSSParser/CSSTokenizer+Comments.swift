extension CSSTokenizer {
  /// "Consume comments" (section 4.3.2).
  mutating func consumeComments() {
    while input.peek() == "/", input.peekSecond() == "*" {
      input.consume()
      input.consume()
      while let scalar = input.consume() {
        if scalar == "*", input.peek() == "/" {
          input.consume()
          break
        }
      }
    }
  }
}
