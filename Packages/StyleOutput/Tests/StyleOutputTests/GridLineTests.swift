import StyleOutput
import Testing

/// Grid placements with line names, as `named-grid-lines.json` gives them.
@Suite struct GridLineTests {
  private func styles() throws -> [ComputedStyle] {
    let tree = try Fixture.namedGridLines.styledTree()
    let root = try #require(tree.root)
    return tree.children(of: root).map { tree.style(of: $0) }
  }

  @Test func aNameAloneHasNoNumber() throws {
    let style = try styles()[0]

    #expect(style.gridRowStart == .named("header", line: nil))
    #expect(style.gridColumnEnd == .named("header", line: nil))
  }

  @Test func aNameMayHaveANumberOrASpan() throws {
    let style = try styles()[1]

    #expect(style.gridColumnStart == .named("main", line: -2))
    #expect(style.gridColumnEnd == .namedSpan("side", count: 3))
    #expect(style.gridRowEnd == .namedSpan("side", count: 1))
    #expect(style.gridRowStart == .span(2))
  }
}
