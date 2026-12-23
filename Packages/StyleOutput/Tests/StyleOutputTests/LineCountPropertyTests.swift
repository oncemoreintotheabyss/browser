import StyleOutput
import Testing

/// `column-span`, `hyphenate-limit-lines`, and `max-lines` as
/// `every-property.json` gives them, and their initial values.
@Suite struct LineCountPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.columnSpan == .all)
    #expect(style.hyphenateLimitLines == .integer(2))
    #expect(style.maxLines == .integer(5))
  }

  @Test func initialValuesAreKeywords() {
    let style = ComputedStyle()

    #expect(style.columnSpan == .none)
    #expect(style.hyphenateLimitLines == .noLimit)
    #expect(style.maxLines == .none)
  }
}
