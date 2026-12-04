import DOM
import DisplayList
import StyleOutput
import Testing
import Typesetting

@testable import SwiftEngine

/// Hit testing to text positions, words, paragraphs, highlights, and the
/// copied text of `selection.html`, laid out with the fixed width measurer:
/// every character 10 pixels wide, lines 20 tall, paragraphs 100 wide.
///
/// - "Hello   world, again" wraps to "Hello" (y 0), "world," (20), "again"
///   (40).
/// - "Second " and "para" (in an `em`): "Second" (80), "para" (100).
/// - A `pre`: "one" (140), "two" (160).
/// - A right-to-left paragraph, "אבג דה", at y 180, from x 40 to 100.
@Suite struct PageTextTests {
  private let text: PageText

  init() async throws {
    let rendered = RenderedPage(
      document: try await FixtureTransport.document("selection.html"),
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
    text = rendered.text
  }

  /// The styled text node whose text starts with `prefix`.
  private func node(_ prefix: String) throws -> StyledNodeID {
    let tree = text.styledDocument.tree
    let found = (0..<tree.count).map { StyledNodeID(index: $0) }.first {
      tree.text(of: $0)?.hasPrefix(prefix) == true
    }
    return try #require(found)
  }

  private func position(_ prefix: String, _ offset: Int) throws -> TextPosition {
    TextPosition(node: try node(prefix), offset: offset)
  }

  @Test func findsTheCaretPositionNearestAPoint() throws {
    #expect(text.position(at: Point(x: 24, y: 5)) == (try position("Hello", 2)))
  }

  @Test func aPointPastTheEndOfALineGoesToItsEnd() throws {
    #expect(text.position(at: Point(x: 95, y: 5)) == (try position("Hello", 5)))
  }

  @Test func aPointBetweenParagraphsGoesToTheNearerLine() throws {
    // "again" starts at 15, after the three collapsed spaces and "world, ".
    #expect(text.position(at: Point(x: 5, y: 65)) == (try position("Hello", 15)))
    #expect(text.position(at: Point(x: 5, y: 78)) == (try position("Second", 0)))
  }

  @Test func aPointAboveOrBelowThePageGoesToTheFirstOrLastLine() throws {
    #expect(text.position(at: Point(x: 0, y: -50)) == (try position("Hello", 0)))
    #expect(text.position(at: Point(x: 41, y: 900)) == (try position("\u{05D0}", 6)))
  }

  @Test func rightToLeftTextStartsOnTheRight() throws {
    #expect(text.position(at: Point(x: 98, y: 185)) == (try position("\u{05D0}", 0)))
    #expect(text.position(at: Point(x: 88, y: 185)) == (try position("\u{05D0}", 1)))
  }

  @Test func selectsAWord() throws {
    let word = text.word(at: try position("Hello", 10))

    #expect(word == (try position("Hello", 8))...(try position("Hello", 13)))
  }

  @Test func selectsAParagraphAcrossTextNodes() throws {
    let paragraph = text.paragraph(at: try position("para", 1))

    #expect(paragraph == (try position("Second", 0))...(try position("para", 4)))
  }

  @Test func highlightsWhatARangeHolds() throws {
    let selection = Selection(
      anchor: text.boundaryPoint(for: try position("Hello", 8)),
      focus: text.boundaryPoint(for: try position("para", 2))
    )

    #expect(
      text.highlightRanges(for: selection) == [
        try node("Hello"): 8..<20, try node("Second"): 0..<7, try node("para"): 0..<2,
      ])
  }

  @Test func copiesTheWholePageWithLineBreaksBetweenBlocks() throws {
    let all = try #require(text.selectAll())

    #expect(
      text.selectedText(text.highlightRanges(for: all))
        == "Hello world, again\nSecond para\none\ntwo\n\u{05D0}\u{05D1}\u{05D2} \u{05D3}\u{05D4}")
  }

  @Test func copiesPartOfALineWithCollapsedSpaces() throws {
    #expect(text.selectedText([try node("Hello"): 3..<10]) == "lo wo")
  }
}
