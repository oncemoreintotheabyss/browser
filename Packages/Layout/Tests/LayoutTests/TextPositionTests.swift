import Layout
import Testing
import Typesetting

/// What a text fragment says about the text node it came from: where each
/// of its code units is in the node's text, where the caret goes between
/// them, and which way the text reads. Selection and hit testing are built
/// on these. Each case is a file in `Tests/Fixtures/text-positions/`.
@Suite struct TextPositionTests {
  /// The text fragments of a case's layout, in tree order.
  private func texts(_ name: String) throws -> [TextFragment] {
    let file = LayoutCaseFile(folder: "text-positions", name: name)
    let layoutCase = try file.load()
    let tree = DocumentLayout(
      viewport: layoutCase.viewport, textMeasurer: FixedWidthTextMeasurer()
    )
    .fragmentTree(for: layoutCase.tree)
    return tree.root.map { Self.texts(in: .box($0)) } ?? []
  }

  private static func texts(in fragment: Fragment) -> [TextFragment] {
    if case .text(let text) = fragment { return [text] }
    return fragment.children.flatMap(texts(in:))
  }

  @Test func collapsedSpacesStandForTheirSource() throws {
    let texts = try texts("collapsed-spaces")

    #expect(texts.map(\.text) == ["a bc"])
    #expect(texts[0].sourceOffsets == [2, 3, 6, 7, 8])
    #expect(texts[0].caretPositions == [0, 10, 20, 30, 40])
    #expect(texts[0].bidiLevel == 0)
  }

  @Test func eachLineStartsWhereItsTextIsInTheNode() throws {
    let texts = try texts("wrapped-lines")

    #expect(texts.map(\.text) == ["abc", "def"])
    #expect(texts.map(\.sourceOffsets) == [[0, 1, 2, 3], [4, 5, 6, 7]])
    #expect(texts.map(\.caretPositions) == [[0, 10, 20, 30], [0, 10, 20, 30]])
  }

  @Test func rightToLeftTextHasItsStartOnTheRight() throws {
    let texts = try texts("right-to-left")

    #expect(texts.map(\.text) == ["ab ", "\u{05D0}\u{05D1}\u{05D2}"])
    #expect(texts.map(\.bidiLevel) == [0, 1])
    #expect(texts.map(\.sourceOffsets) == [[0, 1, 2, 3], [3, 4, 5, 6]])
    #expect(texts.map(\.caretPositions) == [[0, 10, 20, 30], [30, 20, 10, 0]])
  }

  @Test func findsTheSourceOffsetNearestAPoint() throws {
    let text = try texts("collapsed-spaces")[0]

    #expect(text.sourceOffset(nearestTo: -5) == 2)
    #expect(text.sourceOffset(nearestTo: 14) == 3)
    #expect(text.sourceOffset(nearestTo: 16) == 6)
    #expect(text.sourceOffset(nearestTo: 99) == 8)
  }

  @Test func findsTheSourceOffsetNearestAPointInRightToLeftText() throws {
    let text = try texts("right-to-left")[1]

    #expect(text.sourceOffset(nearestTo: 29) == 3)
    #expect(text.sourceOffset(nearestTo: 1) == 6)
  }

  @Test func measuresWhereASourceRangeIs() throws {
    let text = try texts("collapsed-spaces")[0]

    #expect(text.sourceRange == 2..<8)
    #expect(text.horizontalExtent(ofSource: 0..<8) == 0...40)
    #expect(text.horizontalExtent(ofSource: 4..<5) == 10...20)
    #expect(text.horizontalExtent(ofSource: 6..<7) == 20...30)
    #expect(text.horizontalExtent(ofSource: 0..<2) == nil)
  }

  @Test func measuresWhereASourceRangeIsInRightToLeftText() throws {
    let text = try texts("right-to-left")[1]

    #expect(text.isRightToLeft)
    #expect(text.horizontalExtent(ofSource: 3..<4) == 20...30)
    #expect(text.horizontalExtent(ofSource: 4..<6) == 0...20)
  }

  /// `text-transform: uppercase` writes ß as SS; both are the one letter of the text node.
  @Test func transformedTextStandsForItsSource() throws {
    let text = try texts("uppercase")[0]

    #expect(text.text == "STRASSE X")
    #expect(text.sourceOffsets == [0, 1, 2, 3, 4, 4, 5, 6, 8, 9])
    #expect(text.horizontalExtent(ofSource: 4..<5) == 40...60)
    #expect(text.horizontalExtent(ofSource: 3..<4) == 30...40)
  }

  @Test func aTabIsOneCodeUnitAsWideAsItsStop() throws {
    let texts = try texts("preserved-tab")

    #expect(texts.map(\.text) == ["ab", "\t", "c"])
    #expect(texts.map(\.sourceOffsets) == [[0, 1, 2], [2, 3], [3, 4]])
    #expect(texts.map(\.caretPositions) == [[0, 10, 20], [0, 60], [0, 10]])
  }
}
