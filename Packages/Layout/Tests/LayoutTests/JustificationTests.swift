import DisplayList
import StyleOutput
import Testing
import Typesetting

@testable import Layout

/// Where justification adds room, with the fixed-width fake: each character
/// is 10 wide, and each line is widened by 60.
@Suite struct JustificationTests {
  /// How far apart the characters of a justified line are, beyond 10 each.
  private func gaps(_ text: String, _ textJustify: TextJustify = .auto) throws -> [Double] {
    let font = FontRequest(families: [.generic(.serif)], size: 10)
    let line = try #require(
      FixedWidthTextMeasurer().lines(
        of: Paragraph(text: text, font: font, style: ParagraphStyle(whiteSpace: .nowrap)),
        availableWidth: .infinity
      ).first)
    let justification = Justification(
      text: Array(text.utf16), textJustify: { _, _ in textJustify })
    guard let justified = justification.justified(line, to: line.width + 60)?.line else {
      return []
    }
    let lefts = justified.runs.flatMap { run in
      run.run.glyphs.map { run.offset + $0.position.x }
    }.sorted()
    return zip(lefts, lefts.dropFirst()).map { ($1 - $0 - 10).rounded(toPlaces: 3) }
  }

  @Test func wordsMoveApart() throws {
    #expect(try gaps("ab cd ef") == [0, 0, 30, 0, 0, 30, 0])
  }

  @Test func oneWordStays() throws {
    #expect(try gaps("abcdef") == [])
  }

  @Test func ideographsMoveApart() throws {
    #expect(try gaps("漢字漢字") == [20, 20, 20])
  }

  /// A Korean line with spaces keeps its words whole.
  @Test func hangulMovesApartOnlyWithoutSpaces() throws {
    #expect(try gaps("한국 국어") == [0, 0, 60, 0])
    #expect(try gaps("한국어") == [30, 30])
  }

  @Test func thaiMovesApartOnlyWithoutSpaces() throws {
    #expect(try gaps("กข คง") == [0, 0, 60, 0])
    #expect(try gaps("กขค") == [30, 30])
  }

  @Test func ideographsMoveAwayFromLetters() throws {
    #expect(try gaps("漢ab字") == [30, 0, 30])
  }

  /// The space gets wider, and the ideographs on its sides move no further.
  @Test func aSpaceBetweenIdeographsIsOneOpportunity() throws {
    #expect(try gaps("漢 字字") == [0, 30, 30])
  }

  @Test func ideographicPunctuationIsLikeTheTextAroundIt() throws {
    #expect(try gaps("漢。字「字") == [15, 15, 15, 15])
  }

  @Test func leadersStayTogether() throws {
    #expect(try gaps("漢……字") == [30, 0, 30])
  }

  @Test func anEmojiIsLikeTheTextBeforeIt() throws {
    #expect(try gaps("a⭐b c") == [0, 0, 0, 60])
    #expect(try gaps("漢⭐b") == [30, 30])
  }

  /// "Justification must not introduce gaps between the joined typographic
  /// letter units of cursive scripts such as Arabic" (CSS Text 3, section 6.4.4).
  @Test func arabicStays() throws {
    #expect(try gaps("سلام") == [])
  }

  @Test func interWordWidensOnlySpaces() throws {
    #expect(try gaps("漢字 ab", .interWord) == [0, 0, 60, 0])
    #expect(try gaps("漢字", .interWord) == [])
  }

  @Test func interCharacterWidensEveryGap() throws {
    #expect(try gaps("ab 漢", .interCharacter) == [20, 20, 20])
    #expect(try gaps("سلام", .interCharacter) == [])
  }

  @Test func noneWidensNothing() throws {
    #expect(try gaps("ab 漢字", .none) == [])
  }

  /// A tab's stop would move, so only what follows the last one does.
  @Test func textBeforeATabStays() throws {
    let text = "a b\tc d"
    let line = try #require(
      FixedWidthTextMeasurer().lines(
        of: Paragraph(
          text: text, font: FontRequest(families: [.generic(.serif)], size: 10),
          style: ParagraphStyle(whiteSpace: .pre)),
        availableWidth: .infinity
      ).first)
    let opportunities = JustificationOpportunities(
      on: line, of: Array(text.utf16), textJustify: { _, _ in .auto })

    #expect(opportunities.clusters == [5])
  }
}

extension Double {
  fileprivate func rounded(toPlaces places: Int) -> Double {
    let scale = (0..<places).reduce(1.0) { result, _ in result * 10 }
    return (self * scale).rounded() / scale
  }
}
