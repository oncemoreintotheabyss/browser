import StyleOutput
import Testing

@testable import Layout

/// Builds the box tree for every case in `Tests/Fixtures/box-trees/`, and
/// for the StyleOutput package's fixtures, and compares it, as text, with
/// the expected file.
@Suite struct BoxTreeTests {
  @Test(arguments: LayoutCaseFile.boxTrees)
  func buildsAsExpected(file: LayoutCaseFile) throws {
    let root = BoxTreeBuilder(tree: try file.load().tree).build()

    try file.expect(root?.dump() ?? "nothing\n")
  }

  @Test(arguments: ["generated-content", "headings-and-paragraphs", "images", "mixed-inline"])
  func buildsStyleOutputFixture(name: String) throws {
    let root = BoxTreeBuilder(tree: try Fixtures.styledTree(named: name)).build()
    let file = LayoutCaseFile(folder: "style-output-box-trees", name: name)

    try file.expect(try #require(root).dump())
  }

  @Test func emptyTreeHasNoBoxes() {
    #expect(BoxTreeBuilder(tree: StyledTree()).build() == nil)
  }
}
