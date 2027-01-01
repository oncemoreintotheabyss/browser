import DisplayList
import Layout
import Paint
import StyleOutput
import Testing
import Typesetting

/// Text fragments, and the inline boxes around them.
@Suite struct TextTests {
  private func line(_ top: Double, _ children: [Fragment]) -> Fragment {
    .line(
      LineFragment(
        rectangle: Rectangle(left: 0, top: top, width: 100, height: 20),
        baseline: 16,
        children: children
      )
    )
  }

  private func text(_ node: StyledNodeID, _ left: Double, _ string: String) -> Fragment {
    .text(
      TextFragment(
        node: node,
        rectangle: Rectangle(left: left, top: 2, width: 16 * Double(string.count), height: 16),
        baseline: 12.8,
        text: string
      )
    )
  }

  private func run(_ string: String, _ left: Double, _ baseline: Double, _ color: Color) -> Command
  {
    let glyphs = string.unicodeScalars.enumerated().map { index, scalar in
      Glyph(identifier: UInt16(scalar.value), position: Point(x: Double(index) * 16, y: 0))
    }
    let font = Font(source: .installed(postScriptName: "FixedWidth"), size: 16)
    return .drawGlyphRun(
      glyphRun: GlyphRun(
        font: font, origin: Point(x: left, y: baseline), glyphs: glyphs, color: color)
    )
  }

  @Test func textIsDrawnInItsParentsColorOnTheSnappedBaseline() {
    var page = TestPage()
    let paragraph = page.element(style { $0.color = AbsoluteColor(blue) })
    let words = page.text("Hi", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(paragraph, 4, 10, 92, 20, children: [line(0, [text(words, 1.5, "Hi")])]))
      ]
    )
    #expect(page.paint(root) == [whiteCanvas, run("Hi", 5.5, 25, blue)])
  }

  @Test func rightToLeftTextIsShapedRightToLeft() {
    var page = TestPage()
    let paragraph = page.element(style { $0.color = AbsoluteColor(blue) })
    let words = page.text("Hi", in: paragraph)
    let fragment = TextFragment(
      node: words,
      rectangle: Rectangle(left: 1.5, top: 2, width: 32, height: 16),
      baseline: 12.8,
      text: "Hi",
      bidiLevel: 1
    )
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(paragraph, 4, 10, 92, 20, children: [line(0, [.text(fragment)])]))]
    )
    #expect(page.paint(root) == [whiteCanvas, run("iH", 5.5, 25, blue)])
  }

  @Test func inlineBoxPaintsItsBackgroundBeforeItsText() {
    var page = TestPage()
    let paragraph = page.element()
    let span = page.element(
      style { $0.backgroundColor = .absolute(AbsoluteColor(red)) }, in: paragraph)
    let words = page.text("A", in: span)
    let piece = BoxFragment(
      kind: .inline,
      node: span,
      borderBox: Rectangle(left: 10, top: 2, width: 16, height: 16),
      children: [text(words, 0, "A")]
    )
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(paragraph, 0, 0, 100, 20, children: [line(0, [.box(piece)])]))]
    )
    #expect(page.paint(root) == [whiteCanvas, fill(10, 2, 16, 16, red), run("A", 10, 17, .black)])
  }

  @Test func blockBackgroundsAllPaintBeforeAnyText() {
    var page = TestPage()
    let first = page.element()
    let firstText = page.text("A", in: first)
    let second = page.element(style { $0.backgroundColor = .absolute(AbsoluteColor(red)) })
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(first, 0, 0, 100, 20, children: [line(0, [text(firstText, 0, "A")])])),
        .box(block(second, 0, 10, 100, 20)),
      ]
    )
    #expect(page.paint(root) == [whiteCanvas, fill(0, 10, 100, 20, red), run("A", 0, 15, .black)])
  }

  @Test func textFillColorFillsTheGlyphs() {
    var page = TestPage()
    let filled = page.element(
      style {
        $0.color = AbsoluteColor(blue)
        $0.webkitTextFillColor = .absolute(AbsoluteColor(red))
      })
    let filledText = page.text("A", in: filled)
    let current = page.element(style { $0.color = AbsoluteColor(blue) })
    let currentText = page.text("B", in: current)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(filled, 0, 0, 100, 20, children: [line(0, [text(filledText, 0, "A")])])),
        .box(block(current, 0, 20, 100, 20, children: [line(0, [text(currentText, 0, "B")])])),
      ]
    )
    #expect(page.paint(root) == [whiteCanvas, run("A", 0, 15, red), run("B", 0, 35, blue)])
  }

  @Test func hiddenTextAndWhiteSpaceDrawNothing() {
    var page = TestPage()
    let hidden = page.element(style { $0.visibility = .hidden })
    let hiddenText = page.text("A", in: hidden)
    let shown = page.element()
    let tab = page.text("\t", in: shown)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(hidden, 0, 0, 100, 20, children: [line(0, [text(hiddenText, 0, "A")])])),
        .box(
          block(
            shown, 0, 20, 100, 20, children: [line(0, [text(tab, 0, "\t"), text(tab, 16, "  ")])])),
      ]
    )
    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test(arguments: [(4.0, nil), (0.0, 3.0)])
  func spacedTextIsDrawnWhereLayoutPutEachCharacter(letterSpacing: Double, justification: Double?) {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.color = AbsoluteColor(blue)
        $0.letterSpacing = letterSpacing
      })
    let fragment = TextFragment(
      node: page.text("Hey", in: paragraph),
      rectangle: Rectangle(left: 0, top: 2, width: 56, height: 16),
      baseline: 12.8,
      text: "Hey",
      caretPositions: [0, 20, 40, 56],
      spaceJustification: justification
    )
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(paragraph, 0, 0, 100, 20, children: [line(0, [.text(fragment)])]))])
    let run = page.paint(root).compactMap { command -> GlyphRun? in
      if case .drawGlyphRun(let run) = command { run } else { nil }
    }.first
    #expect(run?.glyphs.map(\.position.x) == [0, 20, 40])
  }

  @Test(arguments: [TextDirection.leftToRight, .rightToLeft])
  func systemShaperPutsGlyphsAtTheCaretPositions(direction: TextDirection) throws {
    let spaced = style {
      $0.fontFamily = [.named("Helvetica")]
      $0.fontSize = 20
      $0.letterSpacing = 30
    }
    // In right-to-left text the caret before a character is at its right.
    let isRightToLeft = direction == .rightToLeft
    let runs = SystemGlyphRunShaper().glyphRuns(
      of: isRightToLeft ? "\u{5D0}\u{5D1}" : "fi", style: spaced, color: red,
      at: TextPlacement(
        origin: Point(x: 3, y: 30), direction: direction,
        caretPositions: isRightToLeft ? [100, 50, 0] : [0, 50, 100]))
    let places = runs.flatMap { run in run.glyphs.map { run.origin.x + $0.position.x - 3 } }
    #expect(places.count == 2)
    let (first, second) = (try #require(places.first), try #require(places.last))
    if isRightToLeft {
      #expect((30..<50).contains(first) && (80..<100).contains(second))
    } else {
      #expect(first == 0 && abs(second - 50) < 0.001)
    }
  }

  @Test func systemShaperPlacesRunsFromTheOrigin() throws {
    let helvetica = style {
      $0.fontFamily = [.named("Helvetica")]
      $0.fontSize = 20
    }
    let runs = SystemGlyphRunShaper().glyphRuns(
      of: "Hello",
      style: helvetica,
      color: red,
      at: TextPlacement(origin: Point(x: 3, y: 30))
    )
    let first = try #require(runs.first)
    #expect(first.origin == Point(x: 3, y: 30))
    #expect(first.glyphs.count == 5)
    #expect(first.color == red)
    #expect(first.font.size == 20)
  }
}
