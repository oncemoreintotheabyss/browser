import ConformanceRunner
import Testing
import WPTSubtests

/// web-platform-tests directories that test JavaScript in a browser host, which nothing here runs
/// yet: every subtest of every test file is skipped, so each row measures its whole directory.
@Suite struct WPTNotRunYetTests {
  static let suiteFolder = Test262.packageRoot.appending(
    path: "Suites/wpt", directoryHint: .isDirectory)

  @Test func reportsECMAScript() async throws {
    try await Self.report(directory: "ecmascript", row: "wpt ecmascript")
  }

  /// Import maps belong to JSModules (J10), which has no package yet.
  @Test func reportsImportMaps() async throws {
    try await Self.report(directory: "import-maps", row: "wpt import-maps")
  }

  @Test func reportsJS() async throws {
    try await Self.report(directory: "js", row: "wpt js")
  }

  @Test func reportsWasm() async throws {
    try await Self.report(directory: "wasm", row: "wpt wasm")
  }

  /// Skips every subtest of every test file in `directory`. A file the counter finds no subtest
  /// in still holds one test, so it is one case; a count that is only a lower bound still keeps
  /// the row from being complete.
  static func report(directory: String, row: String) async throws {
    let files = try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
    let folders = PackageFolders(package: Test262.packageRoot)

    #expect(!files.isEmpty, "Run script/bootstrap to fetch web-platform-tests.")
    for file in files {
      let ratchet = Ratchet(
        row: ReportRow(name: row, area: .javaScript, suite: "wpt", path: file.path),
        folders: folders)
      try await ratchet.run(WPTSubtestCases(file: file)) { _ in
        .skip(.needsFeature("a browser host for JavaScript"))
      }
    }
  }
}
