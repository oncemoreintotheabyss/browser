import Testing
import Typesetting

/// Preserved tabs and `tab-size`, with the fixed-width fake: each
/// character, space and "0" included, is 10 pixels wide.
@Suite struct TabSizeTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)

  static func lines(
    _ text: String,
    tabSize: TabSize = .spaces(8),
    letterSpacing: Double = 0,
    width: Double = 1000,
    whiteSpace: WhiteSpace = .preWrap
  ) -> [TextLine] {
    let span = TextSpan(
      text: text, font: font, letterSpacing: letterSpacing, tabSize: tabSize)
    let paragraph = Paragraph(spans: [span], style: ParagraphStyle(whiteSpace: whiteSpace))
    return FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: width)
  }

  @Test func aTabAdvancesToTheNextStopOfEightSpaces() throws {
    let line = try #require(Self.lines("a\tb").only)

    #expect(line.width == 90)
    #expect(line.runs.map(\.run.range) == [0..<1, 2..<3])
    #expect(line.runs.map(\.offset) == [0, 80])
  }

  @Test func tabSizeInSpacesAndInPixels() throws {
    let spaces = try #require(Self.lines("ab\tc", tabSize: .spaces(2)).only)
    let length = try #require(Self.lines("a\tb", tabSize: .length(25)).only)

    #expect(spaces.runs.map(\.offset) == [0, 40])
    #expect(length.runs.map(\.offset) == [0, 25])
  }

  /// CSS Text 3 §4.2: "If this distance is less than 0.5ch, then the
  /// subsequent tab stop is used instead."
  @Test func aStopNearerThanHalfACharacterIsSkipped() throws {
    let skipped = try #require(Self.lines("abc\td", tabSize: .length(32)).only)
    let kept = try #require(Self.lines("ab\tc", tabSize: .length(25)).only)

    #expect(skipped.runs.map(\.offset) == [0, 64])
    #expect(kept.runs.map(\.offset) == [0, 25])
  }

  /// CSS Text 3 §4.2: "If the tab size is zero, preserved tabs are not
  /// rendered."
  @Test func aTabSizeOfZeroDrawsNothing() throws {
    let line = try #require(Self.lines("a\tb", tabSize: .spaces(0)).only)

    #expect(line.width == 20)
  }

  @Test func tabsAreCountedWhenLinesAreFitted() {
    let lines = Self.lines("a\tb c", width: 85)

    #expect(lines.map(\.range) == [0..<2, 2..<5])
    #expect(lines.map(\.width) == [10, 30])
  }

  @Test func textAfterATabStartsAtTheStopWithoutLetterSpacing() throws {
    let line = try #require(Self.lines("ab\tc", tabSize: .length(40), letterSpacing: 2).only)

    #expect(line.runs.map(\.offset) == [0, 40])
    #expect(line.width == 50)
  }
}
