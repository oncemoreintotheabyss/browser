import Testing
import WPTSubtests

/// web-platform-tests directories that test JavaScript in a browser host, which nothing here runs
/// yet: every test file is reported as not run yet with its subtests counted, so each row
/// measures its whole directory.
@Suite struct WPTNotRunYetTests {
  static let suiteFolder = Test262.packageRoot.appending(
    path: "Suites/wpt", directoryHint: .isDirectory)

  @Test func reportsECMAScript() throws {
    try Self.report(directory: "ecmascript", row: "wpt ecmascript")
  }

  /// Import maps belong to JSModules (J10), which has no package yet.
  @Test func reportsImportMaps() throws {
    try Self.report(directory: "import-maps", row: "wpt import-maps")
  }

  @Test func reportsJS() throws {
    try Self.report(directory: "js", row: "wpt js")
  }

  @Test func reportsWasm() throws {
    try Self.report(directory: "wasm", row: "wpt wasm")
  }

  /// Writes a not-run-yet result for every test file in `directory`.
  static func report(directory: String, row: String) throws {
    let files = try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
    let counter = WPTSubtestCounter()

    #expect(!files.isEmpty, "Run script/bootstrap to fetch web-platform-tests.")
    for file in files {
      try ConformanceResult(
        name: row,
        area: .javaScript,
        suite: "wpt",
        path: file.path,
        passing: 0,
        total: 0,
        // A file the counter finds no subtest in still holds one test; a count that is only a
        // lower bound still keeps the row from being complete.
        upstreamTotal: max(1, try counter.count(file).count),
        expectedFailures: 0
      ).write()
    }
  }
}
