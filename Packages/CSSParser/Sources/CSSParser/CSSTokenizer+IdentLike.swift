extension CSSTokenizer {
  /// "Consume an ident-like token" (section 4.3.4).
  mutating func consumeIdentLikeToken() -> CSSToken.Kind {
    let name = consumeIdentSequence()
    guard input.peek() == "(" else { return .identifier(name) }
    input.consume()
    guard name.isASCIICaseInsensitiveMatch(for: "url") else { return .function(name) }

    // `url(` followed by a quote is a function whose argument is a string.
    // One whitespace code point before the quote is left in the input, to
    // become a whitespace token after the function token.
    while input.peek().isWhitespace, input.peekSecond().isWhitespace {
      input.consume()
    }
    let next = input.peek()
    let firstAfterWhitespace = next.isWhitespace ? input.peekSecond() : next
    if firstAfterWhitespace == "\"" || firstAfterWhitespace == "'" {
      return .function(name)
    }
    return consumeURLToken()
  }

  /// The token for a `#`: a hash token when a name follows, or a delimiter.
  mutating func consumeTokenKindStartingWithNumberSign() -> CSSToken.Kind {
    input.consume()
    guard input.peek().isIdent || Self.isValidEscape(input.peek(), input.peekSecond()) else {
      return .delimiter("#")
    }
    let isID = nextWouldStartIdentSequence
    return .hash(consumeIdentSequence(), isID: isID)
  }

  /// The token for an `@`: an at-keyword token when an ident sequence
  /// follows, or a delimiter.
  mutating func consumeTokenKindStartingWithCommercialAt() -> CSSToken.Kind {
    input.consume()
    guard nextWouldStartIdentSequence else { return .delimiter("@") }
    return .atKeyword(consumeIdentSequence())
  }

  /// The token for a `\`: an ident-like token when it starts a valid escape,
  /// or a delimiter.
  mutating func consumeTokenKindStartingWithReverseSolidus() -> CSSToken.Kind {
    if Self.isValidEscape("\\", input.peekSecond()) {
      return consumeIdentLikeToken()
    }
    input.consume()
    return .delimiter("\\")
  }
}

extension String {
  /// Whether this is `lowercaseASCII` when ASCII letters are compared without
  /// regard to case. `lowercaseASCII` must be lowercase ASCII already.
  func isASCIICaseInsensitiveMatch(for lowercaseASCII: String) -> Bool {
    utf8.count == lowercaseASCII.utf8.count
      && zip(utf8, lowercaseASCII.utf8).allSatisfy { byte, lowercaseByte in
        byte == lowercaseByte || (byte >= 0x41 && byte <= 0x5A && byte + 0x20 == lowercaseByte)
      }
  }
}
