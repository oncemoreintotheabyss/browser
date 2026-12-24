import ConformanceRunner
import Testing

/// Holds one folder of test262 to its lists of expected failures, a directory
/// at a time: each directory is a row of its own under `test262 <folder>`,
/// and its list is `Tests/ExpectedFailures/test262/test/<directory>.txt`, one
/// run per line (`file.js mode`), sorted.
struct Test262Ratchet {
  /// The folder below `test/`, such as `built-ins`.
  var folder: String

  /// Checks every directory with outcomes, and every selected directory of
  /// the folder with a list, so a list whose directory has no tests left is
  /// found. A partial run checks without reporting.
  func check(
    _ results: [String: [CaseResult]], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let folders = PackageFolders(package: Test262.packageRoot)
    let listed = try folders.listedPaths(inSuite: "test262")
      .filter { $0.hasPrefix("test/\(folder)/") }
      .map { String($0.dropFirst("test/".count)) }
      .filter(Test262.isSelected)
    let directories = results.filter { !$0.value.isEmpty }.keys
    for directory in Set(directories).union(listed).sorted() {
      let outcomes = results[directory] ?? []
      var ratchet = Ratchet(
        row: ReportRow(
          name: "test262 \(folder)", area: .javaScript, suite: "test262",
          path: "test/\(directory)", spec: folder == "intl402" ? "ecma-402" : "ecmascript"),
        folders: folders)
      ratchet.isReported = !Test262.isPartial && !outcomes.isEmpty
      try ratchet.check(outcomes, sourceLocation: sourceLocation)
    }
  }
}
