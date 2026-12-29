import StyleOutput
import Testing

/// `math-depth`, `math-shift`, and `math-style`, as `every-property.json`
/// gives them, their initial values, and that they inherit.
@Suite struct MathPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.mathDepth == 2)
    #expect(style.mathShift == .compact)
    #expect(style.mathStyle == .compact)
  }

  @Test func initialValues() {
    let style = ComputedStyle()

    #expect(style.mathDepth == 0)
    #expect(style.mathShift == .normal)
    #expect(style.mathStyle == .normal)
  }

  @Test func inherit() {
    var parent = ComputedStyle()
    parent.mathDepth = 3
    parent.mathShift = .compact
    parent.mathStyle = .compact

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.mathDepth == 3)
    #expect(child.mathShift == .compact)
    #expect(child.mathStyle == .compact)
  }
}
