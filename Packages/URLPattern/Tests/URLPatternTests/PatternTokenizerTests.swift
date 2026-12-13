import Testing

@testable import URLPattern

@Suite struct PatternTokenizerTests {
  private func kinds(_ input: String) throws -> [PatternToken.Kind] {
    try PatternTokenizer(input, policy: .strict).tokenize().map(\.kind)
  }

  private func values(_ input: String) throws -> [String] {
    try PatternTokenizer(input, policy: .strict).tokenize().map(\.value)
  }

  @Test func endsEveryListWithAnEndToken() throws {
    #expect(try kinds("") == [.end])
    #expect(try kinds("ab") == [.char, .char, .end])
  }

  @Test func recognizesSyntaxCodePoints() throws {
    #expect(try kinds("{*}?+") == [.open, .asterisk, .close, .otherModifier, .otherModifier, .end])
  }

  @Test func escapedCharTakesTheNextCodePoint() throws {
    let tokens = try PatternTokenizer("a\\:b", policy: .strict).tokenize()
    #expect(tokens.map(\.kind) == [.char, .escapedChar, .char, .end])
    #expect(tokens[1].value == ":")
    #expect(tokens[1].index == 1)
    #expect(tokens[2].index == 3)
  }

  @Test func nameTakesIdentifierCodePoints() throws {
    #expect(try kinds(":foo_1/") == [.name, .char, .end])
    #expect(try values(":foo_1/") == ["foo_1", "/", ""])
    #expect(try values(":$a\u{10450}b") == ["$a\u{10450}b", ""])
  }

  @Test func regexpTakesBalancedNonCapturingGroups() throws {
    #expect(try values("(a(?:b)c)d") == ["a(?:b)c", "d", ""])
    #expect(try values("(\\))") == ["\\)", ""])
  }

  @Test func strictPolicyThrowsOnErrors() {
    for input in [":", "\\", "(", "()", "(?a)", "(a(b))", "(\u{E9})", "(a"] {
      #expect(throws: URLPatternError.self) {
        try PatternTokenizer(input, policy: .strict).tokenize()
      }
    }
  }

  @Test func lenientPolicyAddsInvalidChars() throws {
    let tokens = try PatternTokenizer("a:", policy: .lenient).tokenize()
    #expect(tokens.map(\.kind) == [.char, .invalidChar, .end])
    #expect(tokens[1].value == ":")
  }
}
