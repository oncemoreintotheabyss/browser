import DisplayList
import Foundation
import Layout
import StyleOutput
import Testing
import Typesetting

/// The fixtures Paint builds against: for each styled tree in the StyleOutput
/// package's fixtures that Layout can lay out in full, the fragment tree it
/// lays out to in a viewport 800 wide and 600 tall, as JSON
/// (`Tests/Fixtures/fragment-trees/<name>.json`) and as text beside it.
@Suite struct FragmentTreeFixtureTests {
  static let names = [
    "generated-content", "headings-and-paragraphs", "mixed-inline", "nested-blocks",
  ]

  private static let viewport = Size(width: 800, height: 600)

  private func layout(_ name: String) throws -> FragmentTree {
    DocumentLayout(viewport: Self.viewport, textMeasurer: FixedWidthTextMeasurer())
      .fragmentTree(for: try Fixtures.styledTree(named: name))
  }

  private func jsonURL(_ name: String) -> URL {
    Fixtures.folder.appending(path: "fragment-trees/\(name).json")
  }

  @Test(arguments: names)
  func laysOutAsTheTextSays(name: String) throws {
    let file = LayoutCaseFile(folder: "fragment-trees", name: name)

    try file.expect(try layout(name).dump())
  }

  @Test(arguments: names)
  func laysOutToTheFixture(name: String) throws {
    let tree = try layout(name)
    if Fixtures.isRecording {
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
      try (try encoder.encode(tree) + Data("\n".utf8)).write(to: jsonURL(name))
    }

    let fixture = try JSONDecoder().decode(FragmentTree.self, from: Data(contentsOf: jsonURL(name)))

    #expect(fixture == tree)
  }

  @Test(arguments: names)
  func fixtureSurvivesEncodingAndDecoding(name: String) throws {
    let fixture = try JSONDecoder().decode(FragmentTree.self, from: Data(contentsOf: jsonURL(name)))

    let encoded = try JSONEncoder().encode(fixture)

    #expect(try JSONDecoder().decode(FragmentTree.self, from: encoded) == fixture)
  }

  @Test func everyFixtureFileIsListed() throws {
    let folder = Fixtures.folder.appending(path: "fragment-trees")
    let files = try FileManager.default.contentsOfDirectory(atPath: folder.path())
    let names = files.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }

    #expect(names.sorted() == Self.names.sorted())
  }
}
