import StyleOutput
import Testing

/// `-webkit-text-fill-color`, as `every-property.json` gives it, its initial
/// value, and how it inherits.
@Suite struct TextFillColorTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(
      style.webkitTextFillColor == .absolute(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 0)))
  }

  @Test func initialValueIsCurrentColor() {
    #expect(ComputedStyle().webkitTextFillColor == .currentColor)
  }

  @Test func inheritsAsWritten() {
    var parent = ComputedStyle()
    parent.webkitTextFillColor = .transparent

    #expect(ComputedStyle(inheritingFrom: parent).webkitTextFillColor == .transparent)
  }
}
