import StyleOutput
import Testing

/// `zoom` as `every-property.json` gives it, its initial value, and that it
/// does not inherit.
@Suite struct ZoomTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.zoom == 1.5)
  }

  @Test func initialValueIsOne() {
    #expect(ComputedStyle().zoom == 1)
  }

  @Test func doesNotInherit() {
    var parent = ComputedStyle()
    parent.zoom = 2

    #expect(ComputedStyle(inheritingFrom: parent).zoom == 1)
  }
}
