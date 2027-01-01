import Foundation
import StyleOutput
import Testing

/// The table properties as `every-property.json` gives them, their initial
/// values, and which inherit.
@Suite struct TablePropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.borderCollapse == .collapse)
    #expect(style.borderSpacing == BorderSpacing(horizontal: 3, vertical: 5))
    #expect(style.captionSide == .bottom)
    #expect(style.emptyCells == .hide)
    #expect(style.tableLayout == .fixed)
  }

  @Test func initialValues() {
    let style = ComputedStyle()

    #expect(style.borderCollapse == .separate)
    #expect(style.borderSpacing == .zero)
    #expect(style.captionSide == .top)
    #expect(style.emptyCells == .show)
    #expect(style.tableLayout == .auto)
  }

  @Test func allButTableLayoutInherit() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let parent = tree.style(of: try #require(tree.root))

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.borderCollapse == .collapse)
    #expect(child.borderSpacing == BorderSpacing(horizontal: 3, vertical: 5))
    #expect(child.captionSide == .bottom)
    #expect(child.emptyCells == .hide)
    #expect(child.tableLayout == .auto)
  }
}
