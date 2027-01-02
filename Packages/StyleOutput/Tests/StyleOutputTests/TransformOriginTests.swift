import StyleOutput
import Testing

/// `transform-origin` as `every-property.json` gives it, its initial value,
/// and that it does not inherit.
@Suite struct TransformOriginTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(
      style.transformOrigin
        == TransformOrigin(
          horizontal: .percentage(percent: 100), vertical: .length(pixels: 4), depth: 2))
  }

  @Test func startsAtTheCenterAndDoesNotInherit() {
    var parent = ComputedStyle()
    #expect(parent.transformOrigin == .center)

    parent.transformOrigin.horizontal = .length(pixels: 0)
    #expect(ComputedStyle(inheritingFrom: parent).transformOrigin == .center)
  }
}
