import Foundation
import StyleOutput

/// Where the fixture files are.
enum Fixtures {
  /// This package's `Tests/Fixtures/` folder, found from this file's path.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// This package's folder.
  static let packageFolder = folder.deletingLastPathComponent().deletingLastPathComponent()

  /// The StyleOutput package's `Tests/Fixtures/` folder: the styled trees
  /// every stage builds against.
  static let styleOutputFolder =
    folder
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "StyleOutput/Tests/Fixtures")

  /// A styled tree from the StyleOutput package's fixtures.
  static func styledTree(named name: String) throws -> StyledTree {
    let data = try Data(contentsOf: styleOutputFolder.appending(path: "\(name).json"))
    return try JSONDecoder().decode(StyledTree.self, from: data)
  }

  /// Whether the tests were asked to write what they got in place of what
  /// they expected: `RECORD_FIXTURES=1 script/test`. Review what changed
  /// before committing it.
  static let isRecording = ProcessInfo.processInfo.environment["RECORD_FIXTURES"] == "1"
}
