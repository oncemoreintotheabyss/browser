import StyleOutput
import Testing

/// `flood-color`, `flood-opacity`, `lighting-color`, and
/// `color-interpolation-filters`, as `every-property.json` gives them, their
/// initial values, and which of them inherit.
@Suite struct FilterEffectsPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.colorInterpolationFilters == .sRGB)
    #expect(style.floodColor == .absolute(AbsoluteColor(red: 0, green: 0.5, blue: 0, alpha: 1)))
    #expect(style.floodOpacity == 0.5)
    #expect(style.lightingColor == .currentColor)
  }

  @Test func initialValues() {
    let style = ComputedStyle()

    #expect(style.colorInterpolationFilters == .linearRGB)
    #expect(style.floodColor == .absolute(.black))
    #expect(style.floodOpacity == 1)
    #expect(style.lightingColor == .absolute(.white))
  }

  @Test func colorInterpolationFiltersReadsItsKeywords() {
    let keywords = ColorInterpolationFilters.allCases.map(\.rawValue)

    #expect(keywords == ["auto", "linearrgb", "srgb"])
  }

  @Test func onlyColorInterpolationFiltersInherits() {
    var parent = ComputedStyle()
    parent.colorInterpolationFilters = .auto
    parent.floodColor = .transparent
    parent.floodOpacity = 0
    parent.lightingColor = .transparent

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.colorInterpolationFilters == .auto)
    #expect(child.floodColor == .absolute(.black))
    #expect(child.floodOpacity == 1)
    #expect(child.lightingColor == .absolute(.white))
  }
}
