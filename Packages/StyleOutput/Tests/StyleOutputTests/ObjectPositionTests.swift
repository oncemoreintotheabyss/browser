import StyleOutput
import Testing

/// `object-position` as `every-property.json` gives it, and its initial
/// value.
@Suite struct ObjectPositionTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    let expected = BackgroundPosition(
      horizontal: .percentage(percent: 25), vertical: .length(pixels: 10))
    #expect(style.objectPosition == expected)
  }

  @Test func initialValueIsTheCenter() {
    #expect(ComputedStyle().objectPosition == .center)
    #expect(
      BackgroundPosition.center
        == BackgroundPosition(
          horizontal: .percentage(percent: 50), vertical: .percentage(percent: 50)))
  }

  @Test func objectFitDecodesAndStartsAsFill() throws {
    let tree = try Fixture.everyProperty.styledTree()
    #expect(tree.style(of: try #require(tree.root)).objectFit == .coverScaleDown)
    #expect(ComputedStyle().objectFit == .fill)
  }
}
