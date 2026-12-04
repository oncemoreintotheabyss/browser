import HTMLParser
import Testing

@Suite struct HTMLTokenizerTests {
  @Test func producesOneCharacterTokenPerCodePointThenEndOfFile() {
    var tokenizer = HTMLTokenizer("hé")

    #expect(tokenizer.nextToken() == .character("h"))
    #expect(tokenizer.nextToken() == .character("é"))
    #expect(tokenizer.nextToken() == .endOfFile)
    #expect(tokenizer.nextToken() == nil)
    #expect(tokenizer.nextToken() == nil)
  }

  @Test func normalizesNewlines() {
    var tokenizer = HTMLTokenizer("a\r\nb\rc\n")

    #expect(Self.text(from: &tokenizer) == "a\nb\nc\n")
  }

  @Test func takesParseErrorsOnce() {
    var tokenizer = HTMLTokenizer("a\n\u{1}")
    _ = Self.text(from: &tokenizer)

    let expected = HTMLParseError(code: "control-character-in-input-stream", line: 2, column: 1)
    #expect(tokenizer.takeParseErrors() == [expected])
    #expect(tokenizer.takeParseErrors().isEmpty)
  }

  @Test func switchesState() {
    var tokenizer = HTMLTokenizer("a\0<b>&amp;")
    tokenizer.switchState(to: .plaintext)

    #expect(Self.text(from: &tokenizer) == "a\u{FFFD}<b>&amp;")
  }

  @Test func keepsAttributesInSourceOrder() {
    var tokenizer = HTMLTokenizer("<A HREF=x Id='y' hidden>")

    let attributes = [
      HTMLAttribute(name: "href", value: "x"),
      HTMLAttribute(name: "id", value: "y"),
      HTMLAttribute(name: "hidden", value: ""),
    ]
    let expected = HTMLToken.startTag(name: "a", attributes: attributes, isSelfClosing: false)
    #expect(tokenizer.nextToken() == expected)
    #expect(tokenizer.nextToken() == .endOfFile)
  }

  @Test func remembersLastStartTagName() {
    var tokenizer = HTMLTokenizer("<title></b>")

    #expect(tokenizer.lastStartTagName == nil)
    _ = tokenizer.nextToken()
    #expect(tokenizer.lastStartTagName == "title")
    #expect(tokenizer.nextToken() == .endTag(name: "b"))
    #expect(tokenizer.lastStartTagName == "title")
  }

  @Test func appliesStateSwitchToTheNextToken() {
    var tokenizer = HTMLTokenizer("<title>a<b></title>c")

    _ = tokenizer.nextToken()
    tokenizer.switchState(to: .rcdata)
    #expect(tokenizer.nextToken() == .character("a"))
    #expect(tokenizer.nextToken() == .character("<"))
    #expect(tokenizer.nextToken() == .character("b"))
    #expect(tokenizer.nextToken() == .character(">"))
    #expect(tokenizer.nextToken() == .endTag(name: "title"))
    #expect(tokenizer.nextToken() == .character("c"))
  }

  @Test func opensCDATASectionOnlyWhenAllowed() {
    var allowed = HTMLTokenizer("<![CDATA[x]]>")
    allowed.isCDATASectionAllowed = true
    #expect(allowed.nextToken() == .character("x"))
    #expect(allowed.nextToken() == .endOfFile)
    #expect(allowed.takeParseErrors().isEmpty)

    var disallowed = HTMLTokenizer("<![CDATA[x]]>")
    #expect(disallowed.nextToken() == .comment("[CDATA[x]]"))
    #expect(disallowed.takeParseErrors().map(\.code) == ["cdata-in-html-content"])
  }

  @Test func readsXMLDeclarationAsComment() {
    var tokenizer = HTMLTokenizer("<?xml version=\"1.0\"?><?XML-StyleSheet?>")

    #expect(tokenizer.nextToken() == .comment("?xml version=\"1.0\"?"))
    #expect(tokenizer.nextToken() == .comment("?XML-StyleSheet?"))
    let expected = HTMLParseError(
      code: "disallowed-processing-instruction-target",
      line: 1,
      column: 6
    )
    #expect(tokenizer.takeParseErrors().first == expected)
  }

  @Test func readsProcessingInstructionWithInvalidTargetAsComment() {
    var tokenizer = HTMLTokenizer("<?a$b>")

    #expect(tokenizer.nextToken() == .comment("?a$b"))
    let expected = HTMLParseError(code: "invalid-processing-instruction-target", line: 1, column: 4)
    #expect(tokenizer.takeParseErrors() == [expected])
  }

  @Test func countsColumnsInUTF16CodeUnits() {
    var tokenizer = HTMLTokenizer("\u{1F600}\0")
    _ = Self.text(from: &tokenizer)

    let expected = HTMLParseError(code: "unexpected-null-character", line: 1, column: 3)
    #expect(tokenizer.takeParseErrors() == [expected])
  }

  /// The text of every character token up to the end of the file.
  private static func text(from tokenizer: inout HTMLTokenizer) -> String {
    var text = ""
    while let token = tokenizer.nextToken() {
      if case .character(let scalar) = token {
        text.unicodeScalars.append(scalar)
      }
    }
    return text
  }
}
