import DisplayList
import Foundation
import Layout
import Paint
import StyleOutput
import Testing

/// Layout's fragment tree fixtures painted, compared with the display lists
/// in `Tests/Fixtures/display-lists/`.
@Suite struct FragmentTreeFixtureTests {
  @Test(arguments: try Fixtures.fragmentTreeNames())
  func paintsTheExpectedDisplayList(name: String) throws {
    let painter = DocumentPainter(
      styledTree: try Fixtures.styledTree(named: name),
      textShaper: FakeGlyphRunShaper()
    )
    let displayList = painter.displayList(for: try Fixtures.fragmentTree(named: name))
    let url = Fixtures.displayListURL(named: name)
    if Fixtures.isRecording {
      try Fixtures.encode(displayList).write(to: url)
    }
    let expected = try JSONDecoder().decode(DisplayList.self, from: Data(contentsOf: url))
    #expect(displayList == expected)
  }

  @Test func everyExpectedDisplayListHasAFragmentTree() throws {
    let folder = Fixtures.folder.appending(path: "display-lists")
    let expected = try FileManager.default.contentsOfDirectory(
      atPath: folder.path(percentEncoded: false)
    )
    .map { String($0.dropLast(".json".count)) }
    .sorted()
    #expect(expected == (try Fixtures.fragmentTreeNames()))
  }
}
