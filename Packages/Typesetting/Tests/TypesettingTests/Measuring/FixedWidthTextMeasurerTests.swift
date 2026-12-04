import DisplayList
import Testing
import Typesetting

/// Breaking paragraphs into lines, with the fixed-width fake so that every
/// width is exact: each character is one em, 10 pixels here.
@Suite struct FixedWidthTextMeasurerTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)

  static func lines(
    _ text: String,
    width: Double,
    style: ParagraphStyle = ParagraphStyle()
  ) -> [TextLine] {
    FixedWidthTextMeasurer().lines(
      of: Paragraph(text: text, font: font, style: style), availableWidth: width)
  }

  /// The text of each line, hanging white space and line feeds included.
  static func texts(_ text: String, width: Double, style: ParagraphStyle = ParagraphStyle())
    -> [String]
  {
    let units = Array(text.utf16)
    return lines(text, width: width, style: style).map {
      String(decoding: units[$0.range], as: UTF16.self)
    }
  }

  @Test func emptyTextHasNoLines() {
    #expect(Self.lines("", width: 100).isEmpty)
  }

  @Test func textThatFitsIsOneLine() throws {
    let line = try #require(Self.lines("ab cd", width: 50).only)

    #expect(line.range == 0..<5)
    #expect(line.width == 50)
    #expect(line.trailingWhitespaceWidth == 0)
    #expect(line.ascent == 8)
    #expect(line.descent == 2)
    #expect(line.lineGap == 0)
    #expect(!line.endsWithForcedBreak)
  }

  @Test func linesWrapAtSpacesAndTheSpaceHangs() {
    let lines = Self.lines("ab cd", width: 30)

    #expect(lines.map(\.range) == [0..<3, 3..<5])
    #expect(lines.map(\.width) == [20, 20])
    #expect(lines.map(\.trailingWhitespaceWidth) == [10, 0])
    #expect(lines[0].runs.map(\.run.range) == [0..<2])
  }

  @Test func eachLineTakesAsManyWordsAsFit() {
    #expect(Self.texts("aa bb cc dd ee", width: 50) == ["aa bb ", "cc dd ", "ee"])
  }

  @Test func anInfiniteWidthBreaksOnlyAtForcedBreaks() {
    #expect(Self.texts("aa bb cc\ndd ee", width: .infinity) == ["aa bb cc\n", "dd ee"])
  }

  @Test func aWordWiderThanTheLineOverflows() {
    let lines = Self.lines("abcdef gh", width: 30)

    #expect(lines.map(\.width) == [60, 20])
  }

  @Test func overflowWrapBreaksAWordThatDoesNotFit() {
    let style = ParagraphStyle(overflowWrap: .breakWord)

    #expect(Self.texts("abcdefg hi", width: 30, style: style) == ["abc", "def", "g ", "hi"])
  }

  @Test func lineFeedsForceBreaks() {
    let lines = Self.lines("ab\n\ncd", width: 100)

    #expect(lines.map(\.range) == [0..<3, 3..<4, 4..<6])
    #expect(lines.map(\.endsWithForcedBreak) == [true, true, false])
    #expect(lines.map(\.width) == [20, 0, 20])
    #expect(lines[1].runs.isEmpty)
    #expect(lines[1].ascent == 8)
  }

  @Test func nowrapBreaksOnlyAtLineFeeds() {
    let style = ParagraphStyle(whiteSpace: .nowrap)

    #expect(Self.texts("ab cd ef\ngh", width: 30, style: style) == ["ab cd ef\n", "gh"])
  }

  @Test func preKeepsTrailingSpacesInTheWidth() {
    let lines = Self.lines("ab  \ncd", width: 30, style: ParagraphStyle(whiteSpace: .pre))

    #expect(lines.map(\.range) == [0..<5, 5..<7])
    #expect(lines.map(\.width) == [40, 20])
    #expect(lines.map(\.trailingWhitespaceWidth) == [0, 0])
  }

  @Test func wordBreakBreakAllBreaksInsideWords() {
    let style = ParagraphStyle(wordBreak: .breakAll)

    #expect(Self.texts("abcd ef", width: 30, style: style) == ["abc", "d e", "f"])
  }

  @Test func lineBreakAnywhereBreaksBetweenAnyCharacters() {
    let style = ParagraphStyle(lineBreak: .anywhere)

    #expect(Self.texts("a.b,c", width: 20, style: style) == ["a.", "b,", "c"])
  }

  @Test func rightToLeftTextIsReorderedOnItsLine() throws {
    let line = try #require(Self.lines("ab \u{05D0}\u{05D1}", width: 100).only)

    #expect(line.runs.map(\.run.range) == [0..<3, 3..<5])
    #expect(line.runs.map(\.offset) == [0, 30])
    #expect(line.runs.map(\.bidiLevel) == [0, 1])
    #expect(line.runs[1].run.glyphs.map(\.identifier) == [0x05D1, 0x05D0])
  }

  @Test func aRightToLeftParagraphPutsItsFirstWordOnTheRight() throws {
    let style = ParagraphStyle(direction: .rightToLeft)
    let line = try #require(Self.lines("\u{05D0}\u{05D1} ab", width: 100, style: style).only)

    #expect(line.runs.map(\.run.range) == [3..<5, 0..<3])
    #expect(line.runs.map(\.offset) == [0, 20])
    #expect(line.runs.map(\.bidiLevel) == [2, 1])
    #expect(line.runs[1].run.glyphs.map(\.identifier) == [0x20, 0x05D1, 0x05D0])
  }

  @Test func spansKeepTheirFontsAndTheTallestSetsTheLine() throws {
    let big = FontRequest(families: [.generic(.serif)], size: 20)
    let paragraph = Paragraph(spans: [
      TextSpan(text: "ab", font: Self.font), TextSpan(text: "\u{1F44D}c", font: big),
    ])
    let line = try #require(FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: 100).only)

    #expect(line.runs.map(\.spanIndex) == [0, 1])
    #expect(line.runs.map(\.run.range) == [0..<2, 2..<5])
    #expect(line.runs[1].run.glyphs.map(\.cluster) == [2, 4])
    #expect(line.runs.map(\.offset) == [0, 20])
    #expect(line.width == 60)
    #expect(line.ascent == 16)
    #expect(line.descent == 4)
  }

  @Test func aRunConvertsToADisplayListGlyphRun() throws {
    let run = try #require(Self.lines("ab", width: 100).first?.runs.first)
    let glyphRun = run.run.glyphRun(
      origin: Point(x: 5, y: 8), color: Color(red: 0, green: 0, blue: 0))

    #expect(glyphRun.font == Font(source: .installed(postScriptName: "FixedWidth"), size: 10))
    #expect(glyphRun.glyphs.map(\.position.x) == [0, 10])
  }

  @Test func metricsAreAhemsAtTheRequestedSize() {
    let metrics = FixedWidthTextMeasurer().metrics(of: FontRequest(families: [], size: 20))

    #expect(metrics?.ascent == 16)
    #expect(metrics?.descent == 4)
    #expect(metrics?.normalLineHeight == 20)
  }
}

extension Array {
  /// The one element of a one-element array.
  var only: Element? {
    count == 1 ? first : nil
  }
}
