import Testing
import Typesetting

/// Atomic inlines (images, inline blocks) in a paragraph, with the
/// fixed-width fake: each character is 10 pixels wide.
@Suite struct AtomicInlineTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)
  static let image = AtomicInline(width: 25, ascent: 20, descent: 5)

  static func text(_ text: String) -> TextSpan {
    TextSpan(text: text, font: font)
  }

  static func object(width: Double = 25) -> TextSpan {
    TextSpan(atomicInline: AtomicInline(width: width, ascent: 20, descent: 5), font: font)
  }

  static func lines(
    _ spans: [TextSpan],
    width: Double,
    style: ParagraphStyle = ParagraphStyle()
  ) -> [TextLine] {
    FixedWidthTextMeasurer().lines(
      of: Paragraph(spans: spans, style: style), availableWidth: width)
  }

  @Test func anAtomicInlineIsOneObjectReplacementCharacterInTheText() {
    let paragraph = Paragraph(spans: [Self.text("ab"), Self.object(), Self.text("c")])

    #expect(paragraph.text == "ab\u{FFFC}c")
  }

  @Test func anAtomicInlineTakesItsWidthAndIsPlacedBetweenRuns() throws {
    let line = try #require(
      Self.lines([Self.text("ab "), Self.object(), Self.text(" cd")], width: 100).only)

    #expect(line.range == 0..<7)
    #expect(line.width == 85)
    #expect(line.runs.map(\.run.range) == [0..<3, 4..<7])
    #expect(line.runs.map(\.offset) == [0, 55])
    #expect(
      line.atomicInlines == [
        LineAtomicInline(atomicInline: Self.image, spanIndex: 1, offset: 30, bidiLevel: 0)
      ])
  }

  @Test func theFontsOfAnAtomicInlinesSpanDoNotSetTheLinesMetrics() throws {
    let big = FontRequest(families: [], size: 40)
    let spans = [
      Self.text("a"), TextSpan(atomicInline: Self.image, font: big),
    ]
    let line = try #require(Self.lines(spans, width: 100).only)

    #expect(line.ascent == 8)
    #expect(line.descent == 2)
  }

  @Test func aLineOfOnlyAnAtomicInlineHasNoFontMetrics() throws {
    let line = try #require(Self.lines([Self.object()], width: 100).only)

    #expect(line.width == 25)
    #expect(line.ascent == 0)
    #expect(line.runs.isEmpty)
    #expect(line.atomicInlines.map(\.offset) == [0])
  }

  @Test func anAtomicInlineWiderThanTheLineOverflowsAlone() {
    let lines = Self.lines([Self.text("ab "), Self.object(width: 80), Self.text(" c")], width: 50)

    #expect(lines.map(\.range) == [0..<3, 3..<5, 5..<6])
    #expect(lines.map(\.width) == [20, 80, 10])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-007.html and line-breaking-replaced-004.html.
  @Test func linesMayBreakBeforeAndAfterAnAtomicInline() {
    let lines = Self.lines([Self.text("A"), Self.object(width: 10), Self.text("C")], width: 0)

    #expect(lines.map(\.range) == [0..<1, 1..<2, 2..<3])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-008.html and line-breaking-replaced-005.html.
  @Test func keepAllDoesNotKeepAnAtomicInlineWithItsNeighbors() {
    let style = ParagraphStyle(wordBreak: .keepAll)
    let lines = Self.lines(
      [Self.text("A"), Self.object(width: 10), Self.text("C")], width: 0, style: style)

    #expect(lines.map(\.range) == [0..<1, 1..<2, 2..<3])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-009.html and line-breaking-replaced-006.html:
  /// punctuation that may not start a line still may after an atomic
  /// inline.
  @Test func punctuationAfterAnAtomicInlineMayStartALine() {
    let lines = Self.lines([Self.object(width: 10), Self.text(":")], width: 0)

    #expect(lines.map(\.range) == [0..<1, 1..<2])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-001.html, -002.html, and line-breaking-replaced-001.html.
  @Test func aNoBreakSpaceDoesNotGlueAnAtomicInline() {
    let before = Self.lines([Self.text("AB\u{A0}"), Self.object(width: 10)], width: 0)
    let after = Self.lines([Self.object(width: 10), Self.text("\u{A0}CD")], width: 0)

    #expect(before.map(\.range) == [0..<3, 3..<4])
    #expect(after.map(\.range) == [0..<1, 1..<4])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-003.html to -006.html and -010.html to -027.html,
  /// and line-breaking-replaced-002.html and -003.html: glue (other than
  /// U+00A0), word joiners, zero width joiners, and combining marks keep
  /// an atomic inline with what they touch.
  @Test(arguments: [
    "\u{202F}", "\u{2060}", "\u{200D}", "\u{FEFF}", "\u{180E}", "\u{034F}", "\u{2007}",
    "\u{2011}", "\u{0F08}", "\u{0F0C}", "\u{0F12}",
  ])
  func gluingCharactersKeepAnAtomicInlineWithItsNeighbors(glue: String) {
    let before = Self.lines([Self.text("A" + glue), Self.object(width: 10)], width: 0)
    let after = Self.lines([Self.object(width: 10), Self.text(glue + "B")], width: 0)

    #expect(before.count == 1)
    #expect(after.count == 1)
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-atomic-nowrap-001.html and -002.html.
  @Test func nowrapKeepsAtomicInlinesTogether() {
    let style = ParagraphStyle(whiteSpace: .nowrap)
    let spans = [Self.object(width: 10), Self.text("\u{A0}"), Self.object(width: 10)]

    #expect(Self.lines(spans, width: 0, style: style).count == 1)
  }

  @Test func anAtomicInlineIsANeutralForTheBidirectionalAlgorithm() throws {
    let spans = [Self.text("\u{05D0}"), Self.object(width: 10), Self.text("\u{05D1}")]
    let line = try #require(Self.lines(spans, width: 100).only)

    #expect(line.runs.map(\.run.range) == [2..<3, 0..<1])
    #expect(line.atomicInlines.map(\.offset) == [10])
    #expect(line.atomicInlines.map(\.bidiLevel) == [1])
  }

  @Test func atomicInlinesCountInTheIntrinsicWidths() {
    let paragraph = Paragraph(spans: [Self.text("ab "), Self.object(), Self.text(" c")])
    let measurer = FixedWidthTextMeasurer()

    #expect(measurer.maxContentWidth(of: paragraph) == 75)
    #expect(measurer.minContentWidth(of: paragraph) == 25)
  }
}
