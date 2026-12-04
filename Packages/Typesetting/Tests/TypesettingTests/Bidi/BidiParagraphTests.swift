import Testing

@testable import Typesetting

/// The bidirectional algorithm on cases small enough to check by hand.
/// Hebrew letters stand for right-to-left text.
@Suite struct BidiParagraphTests {
  static func levels(_ text: String, base: TextDirection? = nil) -> [UInt8] {
    BidiParagraph(scalars: Array(text.unicodeScalars), baseDirection: base).levels
  }

  /// The text in the order it is drawn, left to right.
  static func drawn(_ text: String, base: TextDirection? = nil) -> String {
    let scalars = Array(text.unicodeScalars)
    let paragraph = BidiParagraph(scalars: scalars, baseDirection: base)
    let levels = BidiLineOrder.levels(ofLine: scalars.indices, in: paragraph)
    var result = String.UnicodeScalarView()
    for index in BidiLineOrder.visualOrder(levels: levels) {
      result.append(scalars[index])
    }
    return String(result)
  }

  @Test func leftToRightTextIsLevelZero() {
    #expect(Self.levels("abc def") == [0, 0, 0, 0, 0, 0, 0])
    #expect(Self.drawn("abc def") == "abc def")
  }

  @Test func rightToLeftTextIsLevelOneAndDrawnReversed() {
    #expect(Self.levels("אבג") == [1, 1, 1])
    #expect(Self.drawn("אבג") == "גבא")
  }

  @Test func baseDirectionComesFromTheFirstStrongCharacter() {
    #expect(
      BidiParagraph(scalars: Array("abc אבג".unicodeScalars), baseDirection: nil).baseLevel == 0)
    #expect(
      BidiParagraph(scalars: Array("אבג abc".unicodeScalars), baseDirection: nil).baseLevel == 1)
    #expect(
      BidiParagraph(scalars: Array("123 אבג".unicodeScalars), baseDirection: nil).baseLevel == 1)
    #expect(BidiParagraph(scalars: Array("123".unicodeScalars), baseDirection: nil).baseLevel == 0)
    #expect(BidiParagraph(scalars: [], baseDirection: nil).baseLevel == 0)
  }

  @Test func aRightToLeftWordInLeftToRightText() {
    #expect(Self.levels("ab אב cd") == [0, 0, 0, 1, 1, 0, 0, 0])
    #expect(Self.drawn("ab אב cd") == "ab בא cd")
  }

  @Test func aLeftToRightWordInRightToLeftText() {
    #expect(Self.levels("אב cd גד") == [1, 1, 1, 2, 2, 1, 1, 1])
    #expect(Self.drawn("אב cd גד") == "דג cd בא")
  }

  @Test func theSameTextReadsDifferentlyInEachBaseDirection() {
    #expect(Self.drawn("אב cd", base: .leftToRight) == "בא cd")
    #expect(Self.drawn("אב cd", base: .rightToLeft) == "cd בא")
  }

  @Test func numbersStayLeftToRightInsideRightToLeftText() {
    #expect(Self.levels("אב 123 גד") == [1, 1, 1, 2, 2, 2, 1, 1, 1])
    #expect(Self.drawn("אב 123 גד") == "דג 123 בא")
  }

  @Test func neutralsBetweenTwoRightToLeftWordsJoinThem() {
    #expect(Self.levels("a אב, גד b") == [0, 0, 1, 1, 1, 1, 1, 1, 0, 0])
  }

  @Test func aBracketPairTakesOneDirection() {
    // Without rule N0 the closing bracket would join the text after it.
    #expect(Self.levels("a (אב) b") == [0, 0, 0, 1, 1, 0, 0, 0])
    #expect(Self.levels("אב (cd) גד", base: .rightToLeft) == [1, 1, 1, 1, 2, 2, 1, 1, 1, 1])
  }

  @Test func anIsolateKeepsItsContentsFromJoiningWhatFollows() {
    // RLI ... PDI around the Hebrew word: the digits after it stay put.
    let isolated = "a \u{2067}אב\u{2069} 12"
    #expect(Self.levels(isolated) == [0, 0, 0, 1, 1, 0, 0, 0, 0])
  }

  @Test func anOverrideForcesADirection() {
    // RLO abc PDF
    #expect(Self.levels("\u{202E}abc\u{202C}") == [0, 1, 1, 1, 1])
    // Where the two invisible controls land is not specified.
    let visible = Self.drawn("x\u{202E}abc\u{202C}y").unicodeScalars.filter { $0.value < 0x80 }
    #expect(String(String.UnicodeScalarView(visible)) == "xcbay")
  }

  @Test func trailingWhitespaceGoesToTheEndOfTheLine() {
    let scalars = Array("אב  ".unicodeScalars)
    let paragraph = BidiParagraph(scalars: scalars, baseDirection: .leftToRight)

    #expect(paragraph.levels == [1, 1, 0, 0])
    #expect(BidiLineOrder.levels(ofLine: 0..<4, in: paragraph) == [1, 1, 0, 0])
    // Broken after the first space, that space trails its line.
    let rightToLeft = BidiParagraph(
      scalars: Array("ab אב".unicodeScalars), baseDirection: .rightToLeft)
    #expect(rightToLeft.levels == [2, 2, 1, 1, 1])
    #expect(BidiLineOrder.levels(ofLine: 0..<3, in: rightToLeft) == [2, 2, 1])
  }

  @Test func visualOrderReversesEachLevelInsideTheOneBelow() {
    #expect(BidiLineOrder.visualOrder(levels: []) == [])
    #expect(BidiLineOrder.visualOrder(levels: [0, 0, 0]) == [0, 1, 2])
    #expect(BidiLineOrder.visualOrder(levels: [1, 1, 1]) == [2, 1, 0])
    #expect(BidiLineOrder.visualOrder(levels: [0, 1, 1, 0]) == [0, 2, 1, 3])
    #expect(BidiLineOrder.visualOrder(levels: [1, 2, 2, 1]) == [3, 1, 2, 0])
    #expect(BidiLineOrder.visualOrder(levels: [2, 2]) == [0, 1])
  }
}
