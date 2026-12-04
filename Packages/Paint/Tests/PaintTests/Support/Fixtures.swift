import DisplayList
import Foundation
import Layout
import StyleOutput

/// Where the fixture files are.
enum Fixtures {
  /// This package's `Tests/Fixtures/` folder, found from this file's path.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The `Packages/` folder.
  static let packagesFolder =
    folder
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// Layout's fragment trees of StyleOutput's styled trees, made for Paint.
  static let fragmentTreesFolder = packagesFolder.appending(
    path: "Layout/Tests/Fixtures/fragment-trees")

  /// The names of Layout's fragment tree fixtures, sorted.
  static func fragmentTreeNames() throws -> [String] {
    try FileManager.default.contentsOfDirectory(
      atPath: fragmentTreesFolder.path(percentEncoded: false)
    )
    .filter { $0.hasSuffix(".json") }
    .map { String($0.dropLast(".json".count)) }
    .sorted()
  }

  /// The styled tree a fragment tree fixture was laid out from.
  static func styledTree(named name: String) throws -> StyledTree {
    let url = packagesFolder.appending(path: "StyleOutput/Tests/Fixtures/\(name).json")
    return try JSONDecoder().decode(StyledTree.self, from: Data(contentsOf: url))
  }

  /// One of Layout's fragment tree fixtures.
  static func fragmentTree(named name: String) throws -> FragmentTree {
    let url = fragmentTreesFolder.appending(path: "\(name).json")
    return try JSONDecoder().decode(FragmentTree.self, from: Data(contentsOf: url))
  }

  /// Where the expected display list of a fragment tree fixture is.
  static func displayListURL(named name: String) -> URL {
    folder.appending(path: "display-lists/\(name).json")
  }

  /// Whether the tests were asked to write what they got in place of what
  /// they expected: `RECORD_FIXTURES=1 script/test`. Review what changed
  /// before committing it.
  static let isRecording = ProcessInfo.processInfo.environment["RECORD_FIXTURES"] == "1"

  /// JSON as the fixtures are written: indented, keys sorted, ending in a
  /// newline.
  static func encode(_ displayList: DisplayList) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return try encoder.encode(displayList) + Data("\n".utf8)
  }
}
