extension CSSTokenizer {
  /// "Consume an ident-like token" (section 4.3.4).
  mutating func consumeIdentLikeToken() -> CSSToken.Kind {
    let name = consumeIdentSequence()
    guard input.peek() == "(" else { return .identifier(name) }
    input.consume()
    guard name.isASCIICaseInsensitiveMatch(for: "url") else { return .function(name) }

    // `url(` followed by a quote is a function whose argument is a string.
    // The specification consumes all but one of the whitespace code points
    // before the quote as part of the function token. We leave them all, so
    // the function token's source range is exactly `url(`; the tokens that
    // result are the same.
    let afterParenthesis = input.offset
    consumeWhitespace()
    if input.peek() == "\"" || input.peek() == "'" {
      input.offset = afterParenthesis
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
    recordParseError(.invalidEscape)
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

  /// This string with its ASCII uppercase letters made lowercase. Unlike
  /// `lowercased()`, it leaves every non-ASCII code point as it is.
  func asciiLowercased() -> String {
    var result = String.UnicodeScalarView()
    for scalar in unicodeScalars {
      let isUppercase = scalar >= "A" && scalar <= "Z"
      result.append(isUppercase ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar)
    }
    return String(result)
  }
}
