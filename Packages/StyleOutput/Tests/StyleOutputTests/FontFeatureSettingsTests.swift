import StyleOutput
import Testing

/// `font-feature-settings` as `every-property.json` gives it, and its
/// initial value.
@Suite struct FontFeatureSettingsTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(
      style.fontFeatureSettings == [
        FontFeatureSetting(tag: "liga", value: 0), FontFeatureSetting(tag: "ss01", value: 1),
      ])
  }

  @Test func initialValueIsNormal() {
    #expect(ComputedStyle().fontFeatureSettings.isEmpty)
  }
}
