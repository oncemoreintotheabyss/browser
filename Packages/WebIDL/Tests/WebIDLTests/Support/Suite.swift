import ConformanceRunner
import Foundation
import Testing

/// The upstream suites `script/bootstrap` links into `Suites/`.
enum Suite {
  static let root = Fixture.testsRoot.deletingLastPathComponent().appending(path: "Suites")

  /// The package's folders, for ConformanceRunner's ratchets.
  static let folders = PackageFolders(package: Fixture.testsRoot.deletingLastPathComponent())

  /// The files in `folder` below `Suites/` whose names end with `suffix`, sorted by name.
  static func files(in folder: String, suffix: String) throws -> [URL] {
    let url = root.appending(path: folder)
    let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
    return names.filter { $0.hasSuffix(suffix) }.sorted().map { url.appending(path: $0) }
  }

  static func text(of url: URL) throws -> String {
    try #require(String(validating: try Data(contentsOf: url), as: UTF8.self))
  }

  /// Checks and reports the files of `row`, each passing unless it is in `failing`.
  static func check(
    _ row: ReportRow, files: [URL], failing: Set<String>,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let outcomes = files.map(\.lastPathComponent).map { name in
      CaseResult(
        id: name,
        outcome: failing.contains(name) ? .fail(expected: "pass", actual: "fail") : .pass)
    }
    try Ratchet(row: row, folders: folders).check(outcomes, sourceLocation: sourceLocation)
  }
}
