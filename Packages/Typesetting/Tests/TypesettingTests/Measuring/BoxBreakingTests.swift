import Testing
import Typesetting

/// `white-space`, `word-break`, `overflow-wrap`, and `line-break` set on
/// inline boxes, and `white-space: break-spaces`, with the fixed-width
/// fake: each character is 10 pixels wide.
@Suite struct BoxBreakingTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)

  /// The text of each line of a paragraph of spans.
  static func texts(
    _ texts: [String],
    boxes: [InlineBox] = [],
    width: Double,
    style: ParagraphStyle = ParagraphStyle()
  ) -> [String] {
    let paragraph = Paragraph(
      spans: texts.map { TextSpan(text: $0, font: font) }, inlineBoxes: boxes, style: style)
    let units = Array(paragraph.text.utf16)
    return FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: width).map {
      String(decoding: units[$0.range], as: UTF16.self)
    }
  }

  static func box(_ spans: Range<Int>, whiteSpace: WhiteSpace) -> InlineBox {
    InlineBox(spans: spans, startEdge: 0, endEdge: 0, whiteSpace: whiteSpace)
  }

  @Test func aNowrapBoxDoesNotBreakAtItsSpaces() {
    let boxes = [Self.box(0..<1, whiteSpace: .nowrap)]

    #expect(Self.texts(["ab cd", " ef"], boxes: boxes, width: 30) == ["ab cd ", "ef"])
  }

  /// web-platform-tests 81d7e265, css/css-text/white-space/
  /// white-space-wrap-after-nowrap-001.html: a space in a box that wraps
  /// is a break, whatever the box around it says.
  @Test func aWrappingBoxInsideANowrapParagraphBreaksAtItsSpaces() {
    let boxes = [Self.box(1..<2, whiteSpace: .normal)]
    let style = ParagraphStyle(whiteSpace: .nowrap)

    #expect(
      Self.texts(["12345", " 67890"], boxes: boxes, width: 60, style: style)
        == ["12345 ", "67890"])
    #expect(
      Self.texts(["12345", " 67890"], boxes: [Self.box(0..<1, whiteSpace: .nowrap)], width: 60)
        == ["12345 ", "67890"])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-ic-001.html and white-space-wrap-after-nowrap-001.html:
  /// between two characters, the nearest common ancestor's `white-space`
  /// decides.
  @Test func betweenTwoBoxesTheirCommonAncestorDecides() {
    let pre = [Self.box(0..<1, whiteSpace: .pre)]
    let nowrapParagraph = ParagraphStyle(whiteSpace: .nowrap)
    let normalBox = [Self.box(1..<2, whiteSpace: .normal)]

    #expect(Self.texts(["口", "口"], boxes: pre, width: 10) == ["口", "口"])
    #expect(
      Self.texts(["口", "口"], boxes: normalBox, width: 10, style: nowrapParagraph) == ["口口"])
    #expect(Self.texts(["口口"], boxes: pre, width: 10) == ["口口"])
  }

  /// web-platform-tests 81d7e265, css/css-text/line-breaking/
  /// line-breaking-009.html to -011.html.
  @Test func aZeroWidthSpaceBetweenPreBoxesBreaks() {
    let boxes = [Self.box(0..<1, whiteSpace: .pre), Self.box(2..<3, whiteSpace: .pre)]

    #expect(Self.texts(["X", "\u{200B}", "X"], boxes: boxes, width: 10) == ["X\u{200B}", "X"])
  }

  @Test func spacesInAPreBoxDoNotHang() {
    let boxes = [Self.box(0..<1, whiteSpace: .pre)]
    let paragraph = Paragraph(
      spans: [TextSpan(text: "ab  ", font: Self.font), TextSpan(text: "\ncd", font: Self.font)],
      inlineBoxes: boxes)
    let lines = FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: 100)

    #expect(lines.map(\.width) == [40, 20])
    #expect(lines.map(\.trailingWhitespaceWidth) == [0, 0])
  }

  @Test func wordBreakOnABoxBreaksOnlyItsText() {
    let boxes = [InlineBox(spans: 1..<2, startEdge: 0, endEdge: 0, wordBreak: .breakAll)]

    #expect(Self.texts(["ab", "cdef"], boxes: boxes, width: 30) == ["abc", "def"])
    #expect(Self.texts(["abcd", "ef"], boxes: boxes, width: 30) == ["abcd", "ef"])
  }

  @Test func overflowWrapOnABoxBreaksOnlyItsWords() {
    let boxes = [InlineBox(spans: 0..<1, startEdge: 0, endEdge: 0, overflowWrap: .breakWord)]

    #expect(Self.texts(["abcdef", " gh"], boxes: boxes, width: 30) == ["abc", "def ", "gh"])
    #expect(Self.texts(["gh ", "abcdef"], boxes: [], width: 30) == ["gh ", "abcdef"])
  }

  @Test func lineBreakAnywhereOnABox() {
    let boxes = [InlineBox(spans: 0..<1, startEdge: 0, endEdge: 0, lineBreak: .anywhere)]

    #expect(Self.texts(["a.b,c"], boxes: boxes, width: 20) == ["a.", "b,", "c"])
  }

  @Test func minContentCountsBreakWordOnABoxAsNoBreak() {
    let boxes = [InlineBox(spans: 0..<1, startEdge: 0, endEdge: 0, overflowWrap: .breakWord)]
    let paragraph = Paragraph(
      spans: [TextSpan(text: "abcdef", font: Self.font)], inlineBoxes: boxes)

    #expect(FixedWidthTextMeasurer().minContentWidth(of: paragraph) == 60)
  }

  /// web-platform-tests 81d7e265, css/css-text/white-space/
  /// break-spaces-003.html, -004.html, -007.html, and -010.html: a break
  /// after every space, and spaces that take room at the end of a line.
  @Test func breakSpacesBreaksAfterEverySpaceAndNothingHangs() {
    let style = ParagraphStyle(whiteSpace: .breakSpaces)

    #expect(Self.texts(["XX X X"], width: 40, style: style) == ["XX ", "X X"])
    #expect(Self.texts([" XX"], width: 20, style: style) == [" ", "XX"])
    #expect(Self.texts([" XXXX XXX"], width: 40, style: style) == [" ", "XXXX ", "XXX"])
    #expect(Self.texts(["XXXX  XX"], width: 40, style: style) == ["XXXX ", " XX"])
  }

  @Test func breakSpacesCountsTrailingSpacesInTheWidth() {
    let paragraph = Paragraph(
      text: "ab  cd", font: Self.font, style: ParagraphStyle(whiteSpace: .breakSpaces))
    let lines = FixedWidthTextMeasurer().lines(of: paragraph, availableWidth: 40)

    #expect(lines.map(\.range) == [0..<4, 4..<6])
    #expect(lines.map(\.width) == [40, 20])
    #expect(lines.map(\.trailingWhitespaceWidth) == [0, 0])
  }
}
