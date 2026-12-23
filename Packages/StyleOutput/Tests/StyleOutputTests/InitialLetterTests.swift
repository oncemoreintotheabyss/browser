import StyleOutput
import Testing

/// `initial-letter` as `every-property.json` gives it, and its initial value.
@Suite struct InitialLetterTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.initialLetter == .letter(size: 3.5, sink: 2))
  }

  @Test func initialValueIsNormal() {
    #expect(ComputedStyle().initialLetter == .normal)
  }
}
