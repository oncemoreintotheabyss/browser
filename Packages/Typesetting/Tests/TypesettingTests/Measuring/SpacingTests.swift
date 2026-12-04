import Testing
import Typesetting

/// `letter-spacing` and `word-spacing`, with the fixed-width fake: each
/// character is 10 pixels wide.
@Suite struct SpacingTests {
  static let font = FontRequest(families: [.generic(.serif)], size: 10)

  static func span(_ text: String, letterSpacing: Double = 0, wordSpacing: Double = 0)
    -> TextSpan
  {
    TextSpan(text: text, font: font, letterSpacing: letterSpacing, wordSpacing: wordSpacing)
  }

  static func lines(_ spans: [TextSpan], width: Double = 1000) -> [TextLine] {
    FixedWidthTextMeasurer().lines(of: Paragraph(spans: spans), availableWidth: width)
  }

  /// CSS Text 3 §7.2 and web-platform-tests 81d7e265, css/css-text/
  /// letter-spacing/letter-spacing-trim-end-001.html: no spacing at the
  /// start or end of a line.
  @Test func letterSpacingGoesBetweenCharactersOnly() throws {
    let line = try #require(Self.lines([Self.span("abc", letterSpacing: 2)]).only)

    #expect(line.width == 34)
    #expect(line.runs.first?.run.glyphs.map(\.position.x) == [0, 12, 24])
    #expect(line.runs.first?.run.advance == 34)
  }

  /// CSS Text 3 §7.2: between letters of two inlines, the average.
  @Test func spacingBetweenTwoSpansIsTheAverage() throws {
    let line = try #require(
      Self.lines([Self.span("ab", letterSpacing: 2), Self.span("cd", letterSpacing: 4)]).only)

    #expect(line.width == 49)
    #expect(line.runs.map(\.offset) == [0, 25])
  }

  @Test func letterSpacingIsCountedWhenLinesAreFitted() {
    let lines = Self.lines([Self.span("ab cd", letterSpacing: 10)], width: 50)

    #expect(lines.map(\.range) == [0..<3, 3..<5])
    #expect(lines.map(\.width) == [30, 30])
  }

  /// CSS Text 3 §7.2: "each consecutive run of atomic inlines ... is
  /// treated as a single typographic character unit."
  @Test func adjacentAtomicInlinesAreOneUnit() throws {
    var object = TextSpan(
      atomicInline: AtomicInline(width: 25, ascent: 20, descent: 0), font: Self.font)
    object.letterSpacing = 10
    let line = try #require(
      Self.lines([
        Self.span("a", letterSpacing: 10), object, object, Self.span("b", letterSpacing: 10),
      ]).only)

    #expect(line.width == 90)
    #expect(line.atomicInlines.map(\.offset) == [20, 45])
    #expect(line.runs.map(\.offset) == [0, 80])
  }

  /// CSS Text 3 §7.2: "Letter spacing ignores invisible zero-width
  /// formatting characters".
  @Test func invisibleCharactersAreNotSpaced() throws {
    let line = try #require(Self.lines([Self.span("a\u{200B}b", letterSpacing: 10)]).only)

    #expect(line.width == 30)
  }

  /// CSS Text 3 §7.2: spacing is inserted after bidi reordering.
  @Test func letterSpacingFollowsVisualOrder() throws {
    let line = try #require(
      Self.lines([Self.span("a", letterSpacing: 2), Self.span("\u{05D0}\u{05D1}")]).only)

    #expect(line.width == 31)
    #expect(line.runs.map(\.offset) == [0, 11])
    #expect(line.runs.last?.run.glyphs.map(\.position.x) == [0, 10])
  }

  @Test func wordSpacingWidensEachWordSeparatorOnBothSides() throws {
    let line = try #require(Self.lines([Self.span("a b\u{A0}c", wordSpacing: 4)]).only)

    #expect(line.width == 58)
    #expect(line.runs.first?.run.glyphs.map(\.position.x) == [0, 12, 24, 36, 48])
  }

  @Test func spacingCountsInTheIntrinsicWidths() {
    let paragraph = Paragraph(spans: [Self.span("ab cd", letterSpacing: 10, wordSpacing: 5)])

    #expect(FixedWidthTextMeasurer().maxContentWidth(of: paragraph) == 95)
    #expect(FixedWidthTextMeasurer().minContentWidth(of: paragraph) == 30)
  }
}
