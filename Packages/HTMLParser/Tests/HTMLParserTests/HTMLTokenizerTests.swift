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
