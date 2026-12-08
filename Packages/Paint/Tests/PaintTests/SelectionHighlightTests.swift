import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Selected text: a rectangle in the selection color behind the selected
/// part of each text fragment, as tall as its line box.
@Suite struct SelectionHighlightTests {
  private let highlight = Color(red: 0.7, green: 0.84, blue: 1)

  /// A line box 20 tall at `top` in its block.
  private func line(_ top: Double, _ children: [Fragment]) -> Fragment {
    .line(
      LineFragment(
        rectangle: Rectangle(left: 0, top: top, width: 100, height: 20),
        baseline: 16,
        children: children
      )
    )
  }

  /// Text 16 pixels a character, 2 below its line's top.
  private func text(
    _ node: StyledNodeID,
    _ left: Double,
    _ string: String,
    bidiLevel: UInt8 = 0,
    from start: Int = 0
  ) -> Fragment {
    let count = string.utf16.count
    let positions = (0...count).map { 16 * Double($0) }
    return .text(
      TextFragment(
        node: node,
        rectangle: Rectangle(left: left, top: 2, width: 16 * Double(count), height: 16),
        baseline: 12.8,
        text: string,
        bidiLevel: bidiLevel,
        sourceOffsets: Array(start...(start + count)),
        caretPositions: bidiLevel % 2 == 1 ? positions.reversed() : positions
      )
    )
  }

  private func run(_ string: String, _ left: Double, _ baseline: Double) -> Command {
    let glyphs = string.unicodeScalars.enumerated().map { index, scalar in
      Glyph(identifier: UInt16(scalar.value), position: Point(x: Double(index) * 16, y: 0))
    }
    let font = Font(source: .installed(postScriptName: "FixedWidth"), size: 16)
    return .drawGlyphRun(
      glyphRun: GlyphRun(
        font: font, origin: Point(x: left, y: baseline), glyphs: glyphs, color: .black))
  }

  @Test func paintsTheSelectedPartBehindTheText() {
    var page = TestPage()
    let paragraph = page.element()
    let words = page.text("Hello", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(paragraph, 4, 10, 92, 20, children: [line(0, [text(words, 0, "Hello")])]))
      ]
    )
    let selection = TextSelectionHighlight(ranges: [words: 1..<3], color: highlight)

    #expect(
      page.paint(root, selection: selection) == [
        whiteCanvas, fill(20, 10, 32, 20, highlight),
        run("Hello", 4, 25),
      ])
  }

  @Test func paintsEachLineOfASelectionThatCrossesLines() {
    var page = TestPage()
    let paragraph = page.element()
    let words = page.text("ab cd", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [
        .box(
          block(
            paragraph, 0, 0, 100, 40,
            children: [line(0, [text(words, 0, "ab")]), line(20, [text(words, 0, "cd", from: 3)])]
          ))
      ]
    )
    let selection = TextSelectionHighlight(ranges: [words: 1..<4], color: highlight)

    #expect(
      page.paint(root, selection: selection) == [
        whiteCanvas,
        fill(16, 0, 16, 20, highlight), run("ab", 0, 15),
        fill(0, 20, 16, 20, highlight), run("cd", 0, 35),
      ])
  }

  @Test func paintsRightToLeftTextFromItsRightEdge() {
    var page = TestPage()
    let paragraph = page.element()
    let words = page.text("abc", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            paragraph, 0, 0, 100, 20, children: [line(0, [text(words, 0, "abc", bidiLevel: 1)])]))
      ]
    )
    let selection = TextSelectionHighlight(ranges: [words: 0..<1], color: highlight)

    #expect(
      page.paint(root, selection: selection) == [
        // The first character, `a`, is drawn rightmost, under its
        // highlight.
        whiteCanvas, fill(32, 0, 16, 20, highlight),
        run("cba", 0, 15),
      ])
  }

  @Test func paintsNothingForTextOutsideTheSelection() {
    var page = TestPage()
    let paragraph = page.element()
    let words = page.text("Hello", in: paragraph)
    let other = page.text("x", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(paragraph, 0, 0, 100, 20, children: [line(0, [text(words, 0, "Hello")])]))
      ]
    )
    let selection = TextSelectionHighlight(ranges: [other: 0..<1], color: highlight)

    #expect(
      page.paint(root, selection: selection) == [
        whiteCanvas, run("Hello", 0, 15),
      ])
  }

  @Test func highlightsSelectedSpacesThatDrawNoGlyphs() {
    var page = TestPage()
    let paragraph = page.element()
    let words = page.text("  ", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(paragraph, 0, 0, 100, 20, children: [line(0, [text(words, 0, "  ")])]))]
    )
    let selection = TextSelectionHighlight(ranges: [words: 0..<2], color: highlight)

    #expect(
      page.paint(root, selection: selection) == [
        whiteCanvas, fill(0, 0, 32, 20, highlight),
      ])
  }
}
