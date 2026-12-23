import StyleOutput
import Testing

/// `counter-increment`, `counter-reset`, and `counter-set` as
/// `every-property.json` gives them, and their initial values.
@Suite struct CounterPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.counterIncrement == [CounterChange(name: "item", value: 2)])
    #expect(
      style.counterReset == [
        CounterChange(name: "chapter", value: 0),
        CounterChange(name: "list-item", value: nil, isReversed: true),
      ])
    #expect(style.counterSet == [CounterChange(name: "page", value: -3)])
  }

  @Test func initialValuesAreNone() {
    let style = ComputedStyle()

    #expect(style.counterIncrement.isEmpty)
    #expect(style.counterReset.isEmpty)
    #expect(style.counterSet.isEmpty)
  }
}
