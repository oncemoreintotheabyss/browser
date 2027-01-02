import DisplayList
import Layout
import Paint
import StyleOutput
import Testing
import Typesetting

/// Lines `text-overflow` hides part of.
@Suite struct TextOverflowTests {
  /// How far a clip reaches where it is open.
  private static let far = 1_000_000.0

  private let inlineBlock = Display.box(outside: .inline, inside: .flowRoot, isListItem: false)

  private func colored(
    _ color: Color, _ configure: (inout ComputedStyle) -> Void
  ) -> ComputedStyle {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  private func clip(from left: Double, to right: Double, lineTop: Double) -> Command {
    .pushClip(
      rectangle: Rectangle(
        left: left, top: lineTop - Self.far, width: right - left, height: 2 * Self.far))
  }

  private func box(_ node: StyledNodeID, _ left: Double) -> Fragment {
    .box(
      BoxFragment(
        kind: .atomicInline, node: node,
        borderBox: Rectangle(left: left, top: 0, width: 20, height: 10)))
  }

  private func line(_ children: [Fragment], _ truncation: LineTruncation) -> Fragment {
    .line(
      LineFragment(
        rectangle: Rectangle(left: 0, top: 0, width: 50, height: 20), baseline: 16,
        children: children, truncation: truncation))
  }

  @Test func theHiddenPartIsClippedAndTheEllipsisIsNot() throws {
    var page = TestPage()
    let paragraph = page.element(style { $0.color = AbsoluteColor(blue) })
    let first = page.element(colored(red) { $0.display = inlineBlock }, in: paragraph)
    let mark = TextFragment(
      node: paragraph, rectangle: Rectangle(left: 30, top: 2, width: 16, height: 16),
      baseline: 12.8, text: "X")
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            paragraph, 4, 10, 50, 20,
            children: [line([box(first, 20)], LineTruncation(right: 30, marks: [mark]))]))
      ])
    let commands = page.paint(root)
    #expect(
      commands.prefix(4) == [
        whiteCanvas, clip(from: -Self.far, to: 34, lineTop: 10), fill(24, 10, 20, 10, red),
        .popClip,
      ])
    guard case .drawGlyphRun(let run) = try #require(commands.last) else {
      Issue.record("The ellipsis is not drawn last")
      return
    }
    #expect(run.origin.x == 34)
    #expect(run.color == blue)
  }

  /// A positioned box on the line is painted later, and hidden all the same.
  @Test func aPositionedBoxIsClippedToTheVisiblePart() {
    var page = TestPage()
    let paragraph = page.element(style { _ in })
    let positioned = page.element(
      colored(red) {
        $0.display = inlineBlock
        $0.position = .relative
      }, in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            paragraph, 4, 10, 50, 20,
            children: [line([box(positioned, 20)], LineTruncation(left: 5, right: 30))]))
      ])
    #expect(
      page.paint(root) == [
        whiteCanvas, clip(from: 9, to: 34, lineTop: 10), fill(24, 10, 20, 10, red), .popClip,
      ])
  }
  private func text(
    _ node: StyledNodeID, _ string: String, left: Double = 0, bidiLevel: UInt8 = 0
  ) -> TextFragment {
    let width = 10 * Double(string.count)
    let carets = (0...string.count).map { 10 * Double($0) }
    return TextFragment(
      node: node, rectangle: Rectangle(left: left, top: 2, width: width, height: 10), baseline: 8,
      text: string, bidiLevel: bidiLevel,
      caretPositions: bidiLevel == 0 ? carets : carets.reversed())
  }

  private func glyphs(_ commands: [Command]) -> [[UInt16]] {
    commands.compactMap {
      guard case .drawGlyphRun(let run) = $0 else { return nil }
      return run.glyphs.map(\.identifier)
    }
  }

  /// The last character that shows is drawn whole, so no clip cuts ink that
  /// leans past its advance (#4220).
  @Test(arguments: [(UInt8(0), "ab"), (1, "dc")])
  func hiddenCharactersAreNotDrawnAndTheRestIsNotClipped(bidiLevel: UInt8, shown: String) {
    var page = TestPage()
    let paragraph = page.element(style { _ in })
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        line(
          [.text(text(paragraph, "abcd", bidiLevel: bidiLevel))],
          LineTruncation(right: 20, marks: [text(paragraph, "-", left: 20)]))
      ])
    let commands = page.paint(root)
    #expect(glyphs(commands) == [shown.utf16.map { $0 }, "-".utf16.map { $0 }])
    #expect(commands.count == 3)
  }

  @Test func aHiddenBoxIsNotPaintedAndAVisibleOneIsNotClipped() {
    var page = TestPage()
    let paragraph = page.element(style { _ in })
    let first = page.element(colored(red) { $0.display = inlineBlock }, in: paragraph)
    let second = page.element(colored(green) { $0.display = inlineBlock }, in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [line([box(first, 0), box(second, 20)], LineTruncation(right: 20))])
    #expect(page.paint(root) == [whiteCanvas, fill(0, 0, 20, 10, red)])
  }

  @Test func anUnderlineEndsWhereTheVisiblePartDoes() {
    var page = TestPage()
    let paragraph = page.element(
      style { $0.textDecorationLine = TextDecorationLine(underline: true) })
    let words = page.text("abcd", in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [line([.text(text(words, "abcd"))], LineTruncation(right: 20))])
    let commands = page.paint(root)
    #expect(commands.contains(clip(from: -Self.far, to: 20, lineTop: 0)))
    #expect(glyphs(commands) == ["ab".utf16.map { $0 }])
  }

  /// A `background-clip: text` background shows through what is drawn: not
  /// through hidden characters, and through the ellipsis (#4219).
  @Test func aBackgroundClippedToTextFollowsTheVisiblePart() throws {
    var page = TestPage()
    let paragraph = page.element(
      colored(red) {
        $0.backgroundClip = [.text]
      })
    var cut = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 50, height: 20), baseline: 16,
      children: [.text(text(paragraph, "abcd"))],
      truncation: LineTruncation(right: 20, marks: [text(paragraph, "-", left: 20)]))
    cut.ellipsis = text(paragraph, "e", left: 40)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(paragraph, 0, 0, 50, 20, children: [.line(cut)]))])
    let runs = page.paint(root).compactMap { command -> [GlyphRun]? in
      guard case .pushGlyphClip(let runs) = command else { return nil }
      return runs
    }
    let shown = try #require(runs.first).map { $0.glyphs.map(\.identifier) }
    #expect(shown == ["ab".utf16.map { $0 }, "-".utf16.map { $0 }])
  }
}
