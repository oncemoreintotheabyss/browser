import StyleOutput
import Testing

/// `overflow-anchor` as `every-property.json` gives it, its initial value,
/// and that it does not inherit.
@Suite struct OverflowAnchorTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.overflowAnchor == OverflowAnchor.none)
  }

  @Test func initialValueIsAuto() {
    #expect(ComputedStyle().overflowAnchor == .auto)
  }

  @Test func doesNotInherit() {
    var parent = ComputedStyle()
    parent.overflowAnchor = .none

    #expect(ComputedStyle(inheritingFrom: parent).overflowAnchor == .auto)
  }
}
