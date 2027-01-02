import StyleOutput
import Testing

/// `overflow-clip-margin` as `every-property.json` gives it, its initial
/// value, and that it does not inherit.
@Suite struct OverflowClipMarginTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.overflowClipMarginTop == OverflowClipMargin(box: .contentBox, offset: 10))
    #expect(style.overflowClipMarginRight == OverflowClipMargin(box: .paddingBox, offset: 6))
    #expect(style.overflowClipMarginBottom == OverflowClipMargin(box: .borderBox, offset: 0))
    #expect(style.overflowClipMarginLeft == OverflowClipMargin(box: .paddingBox, offset: -4))
  }

  @Test func startsAtThePaddingEdgeAndDoesNotInherit() {
    var parent = ComputedStyle()
    #expect(parent.overflowClipMarginTop == .zero)

    parent.overflowClipMarginTop.offset = 5
    #expect(ComputedStyle(inheritingFrom: parent).overflowClipMarginTop == .zero)
  }
}
