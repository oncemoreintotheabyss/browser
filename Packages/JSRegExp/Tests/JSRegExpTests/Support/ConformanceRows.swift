import ConformanceRunner
import Foundation
import Testing

/// The package's conformance ratchets, on ConformanceRunner: the tests known to fail, one per
/// line in `Tests/ExpectedFailures/test262/<path>.txt`. The lists are empty today, so there
/// are no files.
enum ConformanceRows {
  static let folders = PackageFolders(containing: #filePath)

  /// test262's `test/` folder.
  static let testRoot = folders.suites.appending(path: "test262/test")

  /// Checks and reports a directory of test262's generated tests: `built-ins/RegExp/...`.
  static func checkGenerated(_ directory: String, _ results: [CaseResult]) throws {
    let row = ReportRow(
      name: "test262 generated RegExp", area: .javaScript, suite: "test262",
      path: "test/\(directory)", spec: "ecmascript")
    try Ratchet(row: row, folders: folders).check(results)
  }

  /// Checks a fixture of cases ported from test262 (`matches`), without reporting it: the
  /// cases are extracts of upstream files, not the files themselves.
  static func checkPorted(_ fixture: String, _ results: [CaseResult]) throws {
    let row = ReportRow(
      name: "test262 ported RegExp", area: .javaScript, suite: "test262", path: fixture,
      spec: "ecmascript")
    var ratchet = Ratchet(row: row, folders: folders)
    ratchet.isReported = false
    try ratchet.check(results)
  }
}
