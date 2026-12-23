import StyleOutput
import Testing

/// `content-visibility` as `every-property.json` gives it, and its initial
/// value.
@Suite struct ContentVisibilityTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.contentVisibility == .auto)
  }

  @Test func initialValueIsVisible() {
    #expect(ComputedStyle().contentVisibility == .visible)
  }
}
