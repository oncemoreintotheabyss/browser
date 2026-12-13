import ConformanceRunner
import Foundation

/// The hand-written fixtures in `Tests/Fixtures/`, laid out as a package's folders are.
enum Fixtures {
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures", directoryHint: .isDirectory)

  /// `Suites/sample` links to `Checkouts/0123abc`, as `script/fetch-suite` links a suite.
  static func packageFolders(results: URL = temporaryFolder()) -> PackageFolders {
    PackageFolders(
      packageName: "Sample",
      suites: folder.appending(path: "LinkedSuites"),
      expectedFailures: folder.appending(path: "ExpectedFailures"),
      results: results
    )
  }

  /// A new, empty folder for a test to write into.
  static func temporaryFolder() -> URL {
    FileManager.default.temporaryDirectory
      .appending(path: "ConformanceRunnerTests-\(UUID().uuidString)", directoryHint: .isDirectory)
  }
}
