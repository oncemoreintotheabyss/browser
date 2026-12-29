import StyleOutput
import Testing

/// `overscroll-behavior-x`, `overscroll-behavior-y`, and
/// `overscroll-container-type`, as `every-property.json` gives them, their
/// initial values, and that they do not inherit.
@Suite struct OverscrollPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.overscrollBehaviorX == .contain)
    #expect(style.overscrollBehaviorY == OverscrollBehavior.none)
    #expect(style.overscrollContainerType == .push)
  }

  @Test func initialValuesAreAuto() {
    let style = ComputedStyle()

    #expect(style.overscrollBehaviorX == .auto)
    #expect(style.overscrollBehaviorY == .auto)
    #expect(style.overscrollContainerType == .auto)
  }

  @Test func doNotInherit() {
    var parent = ComputedStyle()
    parent.overscrollBehaviorX = .contain
    parent.overscrollBehaviorY = .chain
    parent.overscrollContainerType = .overlay

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.overscrollBehaviorX == .auto)
    #expect(child.overscrollBehaviorY == .auto)
    #expect(child.overscrollContainerType == .auto)
  }
}
