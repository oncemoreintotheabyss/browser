import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// `background-clip: border-area` and `text`, which clip to shapes rather
/// than to one of the box's rectangles.
@Suite struct BackgroundClipTests {
  private let redBackground = StyleColor.absolute(AbsoluteColor(red))

  private func line(_ children: [Fragment]) -> Fragment {
    .line(
      LineFragment(
        rectangle: Rectangle(left: 0, top: 0, width: 100, height: 20),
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

  private func glyphRun(_ string: String, _ left: Double, _ baseline: Double) -> GlyphRun {
    let glyphs = string.unicodeScalars.enumerated().map { index, scalar in
      Glyph(identifier: UInt16(scalar.value), position: Point(x: Double(index) * 16, y: 0))
    }
    let font = Font(source: .installed(postScriptName: "FixedWidth"), size: 16)
    return GlyphRun(font: font, origin: Point(x: left, y: baseline), glyphs: glyphs, color: .black)
  }

  @Test func borderAreaColorFillsEachSideOfTheBorder() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.borderArea]
      })
    let edges = EdgeSizes(top: 1, right: 2, bottom: 3, left: 4)
    let root = block(
      page.root, 0, 0, 100, 40, children: [.box(block(node, 10, 10, 50, 20, border: edges))])
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(10, 10, 50, 1, red),
        fill(58, 11, 2, 16, red),
        fill(10, 27, 50, 3, red),
        fill(10, 11, 4, 16, red),
      ])
  }

  @Test func borderAreaOfABoxWithoutBorderPaintsNothing() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.borderArea]
      })
    let root = block(page.root, 0, 0, 100, 40, children: [.box(block(node, 10, 10, 50, 20))])
    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test func textColorFillsTheBorderBoxInsideTheGlyphsOfTheText() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.text]
      })
    let words = page.text("Hi", in: node)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(node, 4, 10, 92, 20, children: [line([text(words, 1, "Hi")])]))]
    )
    let runs = [glyphRun("Hi", 5, 25)]
    #expect(
      page.paint(root) == [
        whiteCanvas,
        .pushClip(rectangle: Rectangle(left: 4, top: 10, width: 92, height: 20)),
        .pushGlyphClip(glyphRuns: runs),
        fill(4, 10, 92, 20, red),
        .popClip,
        .popClip,
        .drawGlyphRun(glyphRun: runs[0]),
      ])
  }

  @Test func textTakesTheGlyphsOfInFlowDescendantsButNotOfPositionedOnes() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.text]
      })
    let span = page.element(in: node)
    let spanWords = page.text("A", in: span)
    let positioned = page.element(style { $0.position = .absolute }, in: node)
    let positionedWords = page.text("B", in: positioned)
    let piece = BoxFragment(
      kind: .inline,
      node: span,
      borderBox: Rectangle(left: 10, top: 0, width: 16, height: 20),
      children: [text(spanWords, 0, "A")]
    )
    let positionedBox = block(
      positioned, 0, 30, 20, 20, children: [line([text(positionedWords, 0, "B")])])
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [
        .box(block(node, 0, 0, 100, 20, children: [line([.box(piece)]), .box(positionedBox)]))
      ]
    )
    let commands = page.paint(root)
    #expect(commands.contains(.pushGlyphClip(glyphRuns: [glyphRun("A", 10, 15)])))
  }

  @Test func textWithoutGlyphsPaintsNoBackground() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.text]
      })
    let root = block(page.root, 0, 0, 100, 40, children: [.box(block(node, 0, 0, 100, 20))])
    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test func borderAreaTextPaintsInBothTheBorderAndTheGlyphs() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = redBackground
        $0.backgroundClip = [.borderAreaText]
      })
    let words = page.text("Hi", in: node)
    let edges = EdgeSizes(top: 1, right: 0, bottom: 0, left: 0)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(node, 0, 0, 100, 21, border: edges, children: [line([text(words, 0, "Hi")])]))
      ]
    )
    let runs = [glyphRun("Hi", 0, 15)]
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 0, 100, 1, red),
        .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 100, height: 21)),
        .pushGlyphClip(glyphRuns: runs),
        fill(0, 0, 100, 21, red),
        .popClip,
        .popClip,
        .drawGlyphRun(glyphRun: runs[0]),
      ])
  }

  @Test func gradientClippedToTextIsDrawnInsideTheGlyphs() {
    var page = TestPage()
    let gradient = LinearGradient(
      direction: .toBottom,
      stops: [ColorStop(color: redBackground), ColorStop(color: .absolute(AbsoluteColor(blue)))],
      isRepeating: false
    )
    let node = page.element(
      style {
        $0.backgroundImage = [.gradient(.linear(gradient))]
        $0.backgroundClip = [.text]
      })
    let words = page.text("Hi", in: node)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(node, 0, 0, 100, 20, children: [line([text(words, 0, "Hi")])]))]
    )
    let commands = page.paint(root)
    let glyphClip = Command.pushGlyphClip(glyphRuns: [glyphRun("Hi", 0, 15)])
    let clipIndex = commands.firstIndex(of: glyphClip)
    let gradientIndex = commands.firstIndex {
      if case .fillGradient = $0 { return true }
      return false
    }
    #expect(clipIndex != nil)
    #expect(gradientIndex != nil)
    #expect((clipIndex ?? 0) < (gradientIndex ?? 0))
  }
}
