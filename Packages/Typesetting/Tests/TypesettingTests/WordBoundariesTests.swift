import Testing
import Typesetting

/// The word around a place in text, for selecting a word.
@Suite struct WordBoundariesTests {
  @Test func findsTheWordThatHoldsAnOffset() {
    #expect(WordBoundaries.word(at: 7, in: "Hello, world.") == 7..<12)
    #expect(WordBoundaries.word(at: 0, in: "Hello, world.") == 0..<5)
  }

  @Test func takesTheWordBeforeAnOffsetAtItsEnd() {
    #expect(WordBoundaries.word(at: 5, in: "Hello, world.") == 0..<5)
    #expect(WordBoundaries.word(at: 13, in: "Hello, world.") == 12..<13)
  }

  @Test func takesARunOfWhiteSpaceBetweenWords() {
    #expect(WordBoundaries.word(at: 4, in: "one   two") == 3..<6)
  }

  @Test func takesOnePunctuationCharacter() {
    #expect(WordBoundaries.word(at: 2, in: "a (b)") == 2..<3)
  }

  @Test func keepsAContractionWhole() {
    #expect(WordBoundaries.word(at: 2, in: "don't stop") == 0..<5)
  }

  @Test func countsUTF16CodeUnits() {
    #expect(WordBoundaries.word(at: 4, in: "😀 abc") == 3..<6)
  }

  @Test func findsNothingInEmptyText() {
    #expect(WordBoundaries.word(at: 0, in: "") == 0..<0)
  }

  @Test(arguments: [
    ("Hello, (big) world.", ["Hello", "big", "world"]),
    ("don't in·hèrn foo_bar", ["don't", "in·hèrn", "foo_bar"]),
    ("well-known 1st", ["well", "known", "1st"]),
    ("(u.s.a.) ⓐbc 𐐨b", ["u.s.a", "ⓐbc", "𐐨b"]),
    ("", []),
    (" …", []),
  ])
  func listsTheWords(text: String, expected: [String]) {
    let codeUnits = Array(text.utf16)

    let words = WordBoundaries.words(in: text)

    #expect(words.map { String(decoding: codeUnits[$0], as: UTF16.self) } == expected)
  }
}
