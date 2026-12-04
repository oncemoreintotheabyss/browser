import Testing
import Typesetting

/// Inline boxes' start and end edges (margin, border, and padding) on
/// lines, with the fixed-width fake: each character is 10 pixels wide.
@Suite struct InlineBoxTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)

  static func spans(_ texts: [String]) -> [TextSpan] {
    texts.map { TextSpan(text: $0, font: font) }
  }

  static func lines(
    _ texts: [String],
    boxes: [InlineBox],
    width: Double,
    style: ParagraphStyle = ParagraphStyle()
  ) -> [TextLine] {
    let paragraph = Paragraph(spans: spans(texts), inlineBoxes: boxes, style: style)
    return FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: width)
  }

  static func fragment(
    _ boxIndex: Int, offset: Double, width: Double, left: Bool = true, right: Bool = true
  ) -> InlineBoxFragment {
    InlineBoxFragment(
      boxIndex: boxIndex,
      offset: offset,
      width: width,
      includesLeftEdge: left,
      includesRightEdge: right
    )
  }

  @Test func aBoxsEdgesTakeWidthOnItsLine() throws {
    let box = InlineBox(spans: 1..<2, startEdge: 5, endEdge: 7)
    let line = try #require(Self.lines(["ab ", "cd", " ef"], boxes: [box], width: 100).only)

    #expect(line.width == 92)
    #expect(line.runs.map(\.offset) == [0, 35, 62])
    #expect(line.inlineBoxFragments == [Self.fragment(0, offset: 30, width: 32)])
  }

  @Test func edgesCountWhenTheLineIsFitted() {
    let box = InlineBox(spans: 1..<2, startEdge: 5, endEdge: 7)
    let lines = Self.lines(["ab ", "cd", " ef"], boxes: [box], width: 55)

    #expect(lines.map(\.range) == [0..<3, 3..<6, 6..<8])
    #expect(lines.map(\.width) == [20, 32, 20])
  }

  @Test func aBoxSplitAcrossLinesHasItsStartEdgeFirstAndItsEndEdgeLast() {
    let box = InlineBox(spans: 1..<2, startEdge: 5, endEdge: 7)
    let lines = Self.lines(["ab ", "cd ef"], boxes: [box], width: 40)

    #expect(lines.map(\.range) == [0..<3, 3..<6, 6..<8])
    #expect(lines.map(\.width) == [20, 25, 27])
    #expect(lines[0].inlineBoxFragments.isEmpty)
    #expect(lines[1].inlineBoxFragments == [Self.fragment(0, offset: 0, width: 25, right: false)])
    #expect(lines[2].inlineBoxFragments == [Self.fragment(0, offset: 0, width: 27, left: false)])
  }

  @Test func anEndEdgeAfterAHangingSpaceStaysOnItsLine() {
    let box = InlineBox(spans: 0..<1, startEdge: 0, endEdge: 7)
    let lines = Self.lines(["ab ", "cd"], boxes: [box], width: 30)

    #expect(lines.map(\.range) == [0..<3, 3..<5])
    #expect(lines.map(\.width) == [27, 20])
    #expect(lines[0].trailingWhitespaceWidth == 10)
    #expect(lines[0].inlineBoxFragments == [Self.fragment(0, offset: 0, width: 27)])
  }

  @Test func nestedBoxesPutTheOuterEdgesOutside() throws {
    let outer = InlineBox(spans: 0..<3, startEdge: 1, endEdge: 2)
    let inner = InlineBox(spans: 1..<2, startEdge: 3, endEdge: 4)
    let line = try #require(Self.lines(["a", "b", "c"], boxes: [outer, inner], width: 100).only)

    #expect(line.width == 40)
    #expect(line.runs.map(\.offset) == [1, 14, 28])
    #expect(
      line.inlineBoxFragments == [
        Self.fragment(0, offset: 0, width: 40), Self.fragment(1, offset: 11, width: 17),
      ])
  }

  @Test func anEmptyBoxHoldsOneEmptySpanAndStillTakesItsEdges() throws {
    let box = InlineBox(spans: 1..<2, startEdge: 5, endEdge: 5)
    let line = try #require(Self.lines(["a", "", "b"], boxes: [box], width: 100).only)

    #expect(line.width == 30)
    #expect(line.runs.map(\.offset) == [0, 20])
    #expect(line.inlineBoxFragments == [Self.fragment(0, offset: 10, width: 10)])
  }

  @Test func emptyBoxesSideBySideStayInOrder() throws {
    let first = InlineBox(spans: 1..<2, startEdge: 1, endEdge: 1)
    let second = InlineBox(spans: 2..<3, startEdge: 4, endEdge: 4)
    let line = try #require(
      Self.lines(["a", "", "", "b"], boxes: [second, first], width: 100).only)

    #expect(line.width == 30)
    #expect(
      line.inlineBoxFragments == [
        Self.fragment(0, offset: 12, width: 8), Self.fragment(1, offset: 10, width: 2),
      ])
  }

  @Test func aParagraphOfOnlyAnEmptyBoxIsOneEmptyLine() throws {
    let box = InlineBox(spans: 0..<1, startEdge: 5, endEdge: 5)
    let line = try #require(Self.lines([""], boxes: [box], width: 100).only)

    #expect(line.range == 0..<0)
    #expect(line.width == 10)
    #expect(line.inlineBoxFragments == [Self.fragment(0, offset: 0, width: 10)])
  }

  /// CSS Writing Modes 3 §2.4.5: a box that bidi reordering splits on a
  /// line has its left edge (the start edge, for a left-to-right box) on
  /// its left-most fragment and its right edge on its right-most.
  @Test func aBoxSplitByReorderingHasEachEdgeOnTheOutermostFragment() throws {
    let box = InlineBox(spans: 1..<2, startEdge: 3, endEdge: 4)
    let line = try #require(Self.lines(["\u{05D0}", "\u{05D1} c"], boxes: [box], width: 100).only)

    #expect(line.runs.map(\.run.range) == [1..<2, 0..<1, 2..<3, 3..<4])
    #expect(line.runs.map(\.offset) == [3, 13, 23, 33])
    #expect(line.width == 47)
    #expect(
      line.inlineBoxFragments == [
        Self.fragment(0, offset: 0, width: 13, right: false),
        Self.fragment(0, offset: 23, width: 24, left: false),
      ])
  }

  @Test func aRightToLeftBoxHasItsStartEdgeOnTheRight() throws {
    let box = InlineBox(spans: 1..<2, startEdge: 3, endEdge: 4, direction: .rightToLeft)
    let line = try #require(Self.lines(["\u{05D0}", "\u{05D1} c"], boxes: [box], width: 100).only)

    #expect(line.runs.map(\.offset) == [4, 14, 24, 34])
    #expect(
      line.inlineBoxFragments == [
        Self.fragment(0, offset: 0, width: 14, right: false),
        Self.fragment(0, offset: 24, width: 23, left: false),
      ])
  }

  @Test func aRightToLeftBoxSplitAcrossLinesStartsOnTheRightOfItsFirstLine() {
    let style = ParagraphStyle(direction: .rightToLeft)
    let box = InlineBox(spans: 0..<1, startEdge: 3, endEdge: 4, direction: .rightToLeft)
    let lines = Self.lines(["\u{05D0}\u{05D1} \u{05D2}"], boxes: [box], width: 30, style: style)

    #expect(lines.map(\.range) == [0..<3, 3..<4])
    #expect(lines[0].inlineBoxFragments == [Self.fragment(0, offset: 0, width: 23, left: false)])
    #expect(lines[1].inlineBoxFragments == [Self.fragment(0, offset: 0, width: 14, right: false)])
  }

  @Test func edgesCountInTheIntrinsicWidths() {
    let box = InlineBox(spans: 1..<2, startEdge: 5, endEdge: 7)
    let paragraph = Paragraph(spans: Self.spans(["ab ", "cd", " e"]), inlineBoxes: [box])
    let measurer = FixedWidthTextMeasurer()

    #expect(measurer.maxContentWidth(of: paragraph) == 82)
    #expect(measurer.minContentWidth(of: paragraph) == 32)
  }

  @Test func atomicInlinesSitInsideBoxes() throws {
    let object = TextSpan(
      atomicInline: AtomicInline(width: 25, ascent: 20, descent: 0), font: Self.font)
    let box = InlineBox(spans: 0..<1, startEdge: 5, endEdge: 5)
    let paragraph = Paragraph(spans: [object], inlineBoxes: [box])
    let line = try #require(FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: 100).only)

    #expect(line.atomicInlines.map(\.offset) == [5])
    #expect(line.inlineBoxFragments == [Self.fragment(0, offset: 0, width: 35)])
  }
}
