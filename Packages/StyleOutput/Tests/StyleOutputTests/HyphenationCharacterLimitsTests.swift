import StyleOutput
import Testing

/// `hyphenate-limit-chars` as `every-property.json` gives it, and its
/// initial value.
@Suite struct HyphenationCharacterLimitsTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.hyphenateLimitChars == HyphenationCharacterLimits(word: 6, before: nil, after: 2))
  }

  @Test func initialValueIsAuto() {
    #expect(ComputedStyle().hyphenateLimitChars == .auto)
  }
}
