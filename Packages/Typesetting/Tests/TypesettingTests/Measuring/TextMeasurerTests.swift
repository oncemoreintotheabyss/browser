import Testing
import Typesetting

/// Breaking paragraphs into lines with the system's fonts. Advances differ
/// between OS versions, so these check structure and relationships; exact
/// widths are tested through the fake.
@Suite struct TextMeasurerTests {
  static let font = FontRequest(families: [.named("Helvetica")], size: 16)
  static let text = "The quick brown fox jumps over the lazy dog, and then it runs away."

  static func lines(_ text: String = text, width: Double, style: ParagraphStyle = ParagraphStyle())
    -> [TextLine]
  {
    TextMeasurer().lines(of: Paragraph(text: text, font: font, style: style), availableWidth: width)
  }

  @Test func linesTileTheText() {
    let lines = Self.lines(width: 120)
    let ends = lines.map(\.range.upperBound)

    #expect(lines.count > 2)
    #expect(lines.first?.range.lowerBound == 0)
    #expect(ends.last == Self.text.utf16.count)
    #expect(zip(lines, lines.dropFirst()).allSatisfy { $0.range.upperBound == $1.range.lowerBound })
  }

  @Test func everyLineFitsAndItsRunsSitSideBySide() {
    for line in Self.lines(width: 120) {
      #expect(line.width > 0)
      #expect(line.width <= 120)
      #expect(line.trailingWhitespaceWidth > 0 || line == Self.lines(width: 120).last)
      let ends = line.runs.map { $0.offset + $0.run.advance }
      #expect(abs((ends.last ?? 0) - line.width) < 0.001)
    }
  }

  @Test func aWiderWidthNeverNeedsMoreLines() {
    let counts = [80.0, 120, 200, 400, .infinity].map { Self.lines(width: $0).count }

    #expect(counts == counts.sorted(by: >))
    #expect(counts.last == 1)
  }

  @Test func theLineHasTheFontsMetrics() throws {
    let line = try #require(Self.lines(width: .infinity).first)
    let metrics = try #require(TextMeasurer().metrics(of: Self.font))

    #expect(line.ascent == metrics.ascent)
    #expect(line.descent == metrics.descent)
    #expect(metrics.ascent > metrics.descent)
  }

  @Test func preDoesNotWrap() {
    #expect(Self.lines(width: 50, style: ParagraphStyle(whiteSpace: .pre)).count == 1)
  }

  @Test func japaneseBreaksBetweenCharacters() {
    let lines = Self.lines("日本語の文章は単語の間に空白がありません。", width: 80)

    #expect(lines.count > 2)
    #expect(lines.allSatisfy { $0.width <= 80 })
  }

  @Test func anAtomicInlineAddsExactlyItsWidthAndIsNotShaped() throws {
    let words = TextMeasurer().lines(
      of: Paragraph(spans: [
        TextSpan(text: "ab ", font: Self.font), TextSpan(text: "cd", font: Self.font),
      ]),
      availableWidth: .infinity)
    let spans = [
      TextSpan(text: "ab ", font: Self.font),
      TextSpan(atomicInline: AtomicInline(width: 30, ascent: 20, descent: 0), font: Self.font),
      TextSpan(text: "cd", font: Self.font),
    ]
    let line = try #require(
      TextMeasurer().lines(of: Paragraph(spans: spans), availableWidth: .infinity).only)
    let wordsWidth = try #require(words.only).width

    #expect(abs(line.width - wordsWidth - 30) < 0.001)
    #expect(line.runs.map(\.spanIndex) == [0, 2])
    #expect(line.atomicInlines.map(\.spanIndex) == [1])
  }

  @Test func inlineBoxEdgesAddExactlyTheirWidths() throws {
    let spans = [TextSpan(text: "ab ", font: Self.font), TextSpan(text: "cd", font: Self.font)]
    let plain = try #require(
      TextMeasurer().lines(of: Paragraph(spans: spans), availableWidth: .infinity).only)
    let box = InlineBox(spans: 1..<2, startEdge: 6, endEdge: 9)
    let boxed = try #require(
      TextMeasurer().lines(
        of: Paragraph(spans: spans, inlineBoxes: [box]), availableWidth: .infinity
      ).only)
    let fragment = try #require(boxed.inlineBoxFragments.only)

    #expect(abs(boxed.width - plain.width - 15) < 0.001)
    #expect(abs(fragment.offset + fragment.width - boxed.width) < 0.001)
    #expect(abs(boxed.runs[1].offset - fragment.offset - 6) < 0.001)
  }

  @Test func textInTwoSizesFitsInItsOwnWidth() {
    for size in 7...15 {
      let small = FontRequest(families: [.named("Helvetica")], size: Double(size) * 4 / 3)
      let spans = [
        TextSpan(text: "Dow dumped record amount", font: Self.font),
        TextSpan(text: " (flood light)", font: small),
      ]
      let paragraph = Paragraph(spans: spans)
      let width = TextMeasurer().maxContentWidth(of: paragraph)

      #expect(TextMeasurer().lines(of: paragraph, availableWidth: width).count == 1)
    }
  }

  @Test func mixedDirectionTextIsInFontsARasterizerCanFind() throws {
    let line = try #require(
      Self.lines("Hello \u{05E9}\u{05DC}\u{05D5}\u{05DD} world", width: .infinity).only)

    #expect(line.runs.filter { $0.bidiLevel == 1 }.map(\.run.range) == [6..<10])
    #expect(line.runs.filter { $0.bidiLevel == 0 }.count == line.runs.count - 1)
    #expect(line.runs.allSatisfy { !$0.run.glyphs.isEmpty })
    let offsets = line.runs.map(\.offset)
    #expect(offsets == offsets.sorted())
  }
}
