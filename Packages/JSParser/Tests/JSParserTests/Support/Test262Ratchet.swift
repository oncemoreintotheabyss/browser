import ConformanceRunner
import Testing

/// Holds one of the parser's two ratchets over test262 to its lists of expected failures, a
/// directory at a time: each directory is a row of its own under `name`, and its list is
/// `Tests/ExpectedFailures/<list>/test262/test/<directory>.txt`, one run per line.
struct Test262Ratchet {
  /// The report's row, such as `test262 parse`.
  var name: String
  /// The folder below `Tests/ExpectedFailures/` that keeps this ratchet's lists apart from the
  /// other's, such as `Parse`.
  var list: String

  private var folders: PackageFolders {
    PackageFolders(package: Test262.packageRoot).keepingLists(under: list)
  }

  /// Checks and reports every directory with outcomes, and every directory with a list, so a
  /// list whose directory has no tests left is found.
  func check(
    _ results: [String: [CaseResult]], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let directories = results.filter { !$0.value.isEmpty }.keys.map { "test/\($0)" }
    let listed = try folders.listedPaths(inSuite: "test262")
    for path in Set(directories).union(listed).sorted() {
      let outcomes = results[String(path.dropFirst("test/".count))] ?? []
      var ratchet = Ratchet(
        row: ReportRow(
          name: name, area: .javaScript, suite: "test262", path: path, spec: "ecmascript"),
        folders: folders)
      ratchet.isReported = !outcomes.isEmpty
      try ratchet.check(outcomes, sourceLocation: sourceLocation)
    }
  }
}
