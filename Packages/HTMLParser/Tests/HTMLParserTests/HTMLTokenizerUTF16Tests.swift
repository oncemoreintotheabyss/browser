import HTMLParser
import Testing

/// Input given as UTF-16 code units, as a script's string is, which can hold a lone surrogate.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#preprocessing-the-input-stream
@Suite struct HTMLTokenizerUTF16Tests {
  static func run(_ units: [UInt16]) -> (text: String, errors: [HTMLParseError]) {
    var tokenizer = HTMLTokenizer(utf16: units)
    var text = ""
    while let token = tokenizer.nextToken() {
      if case .character(let scalar) = token { text.unicodeScalars.append(scalar) }
    }
    return (text, tokenizer.takeParseErrors())
  }

  @Test func aLoneSurrogateIsAnErrorAndBecomesAReplacementCharacter() {
    let (text, errors) = Self.run([0x61, 0xDFFF, 0x62])

    #expect(text == "a\u{FFFD}b")
    #expect(errors == [HTMLParseError(code: "surrogate-in-input-stream", line: 1, column: 2)])
  }

  @Test func aSurrogatePairIsOneCodePoint() {
    let (text, errors) = Self.run([0xD83D, 0xDE00, 0x61])

    #expect(text == "\u{1F600}a")
    #expect(errors.isEmpty)
  }

  @Test func aReplacementCharacterInTheInputIsNotAnError() {
    let (text, errors) = Self.run([0xFFFD, 0xD800])

    #expect(text == "\u{FFFD}\u{FFFD}")
    #expect(errors == [HTMLParseError(code: "surrogate-in-input-stream", line: 1, column: 2)])
  }
}
