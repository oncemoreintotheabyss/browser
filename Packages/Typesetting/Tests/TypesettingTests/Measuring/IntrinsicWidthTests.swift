import Testing
import Typesetting

/// A paragraph's min-content and max-content widths, with the fake: each
/// character is 10 pixels wide.
@Suite struct IntrinsicWidthTests {
  static let measurer = FixedWidthTextMeasurer()

  static func paragraph(_ text: String, style: ParagraphStyle = ParagraphStyle()) -> Paragraph {
    Paragraph(text: text, font: FontRequest(families: [], size: 10), style: style)
  }

  @Test func maxContentIsTheWidestLineWhenNothingWraps() {
    #expect(Self.measurer.maxContentWidth(of: Self.paragraph("ab cde\nf")) == 60)
  }

  @Test func minContentIsTheWidestWord() {
    #expect(Self.measurer.minContentWidth(of: Self.paragraph("ab cdef g")) == 40)
  }

  @Test func overflowWrapAnywhereCountsButBreakWordDoesNot() {
    let anywhere = Self.paragraph("ab cdef", style: ParagraphStyle(overflowWrap: .anywhere))
    let breakWord = Self.paragraph("ab cdef", style: ParagraphStyle(overflowWrap: .breakWord))

    #expect(Self.measurer.minContentWidth(of: anywhere) == 10)
    #expect(Self.measurer.minContentWidth(of: breakWord) == 40)
  }

  @Test func nowrapMakesMinContentTheWholeLine() {
    let paragraph = Self.paragraph("ab cdef", style: ParagraphStyle(whiteSpace: .nowrap))

    #expect(Self.measurer.minContentWidth(of: paragraph) == 70)
  }

  @Test func anEmptyParagraphHasNoWidth() {
    #expect(Self.measurer.minContentWidth(of: Self.paragraph("")) == 0)
    #expect(Self.measurer.maxContentWidth(of: Self.paragraph("")) == 0)
  }
}
