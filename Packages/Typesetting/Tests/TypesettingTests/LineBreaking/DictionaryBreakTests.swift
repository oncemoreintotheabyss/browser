import Testing
import Typesetting

/// Thai, Lao, Khmer, and Myanmar (line breaking class SA) break between
/// words, which only a dictionary knows: CoreFoundation's word tokenizer.
/// The word lists are the system's, so these check sentences whose words
/// are common, and assert where lines break with the fake at width zero,
/// where every line is one word.
@Suite struct DictionaryBreakTests {
  static func words(_ text: String, style: ParagraphStyle = ParagraphStyle()) -> [String] {
    let font = FontRequest(families: [], size: 10)
    let paragraph = Paragraph(text: text, font: font, style: style)
    let units = Array(text.utf16)
    return FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: 0).map {
      String(decoding: units[$0.range], as: UTF16.self)
    }
  }

  @Test(arguments: [
    ["เป็น", "ภาษา"],
    ["ພາສາ", "ລາວ"],
    ["គឺជា", "ភាសា"],
    ["စကား", "သည်"],
  ])
  func eachScriptBreaksBetweenWords(words: [String]) {
    #expect(Self.words(words.joined()).count >= 2)
    #expect(Self.words(words.joined()).joined() == words.joined())
  }

  @Test func aThaiSentenceBreaksAtItsWords() {
    #expect(Self.words("เป็นภาษาที่สวยงาม") == ["เป็น", "ภาษา", "ที่", "สวยงาม"])
  }

  @Test func noLineBreaksInsideACharacter() {
    for line in Self.words("ภาษาไทยเป็นภาษาที่สวยงาม") {
      #expect(line.unicodeScalars.first?.properties.generalCategory != .nonspacingMark)
    }
  }

  @Test func nowrapStillKeepsThaiOnOneLine() {
    #expect(Self.words("เป็นภาษาที่สวยงาม", style: ParagraphStyle(whiteSpace: .nowrap)).count == 1)
  }

  @Test func latinTextIsNotSplitIntoWordsByTheDictionary() {
    #expect(Self.words("helloworld") == ["helloworld"])
  }
}
