import StyleOutput
import Testing

/// `text-combine-upright` as `every-property.json` gives it, and its
/// initial value.
@Suite struct TextCombineUprightTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.textCombineUpright == .digits(3))
  }

  @Test func initialValueIsNone() {
    #expect(ComputedStyle().textCombineUpright == TextCombineUpright.none)
  }
}
