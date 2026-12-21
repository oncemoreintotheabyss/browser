import ConformanceRunner
import Testing
import WPTSubtests

/// web-platform-tests directories that test JavaScript in a browser host, which nothing here runs
/// yet: every subtest of every test file is skipped, so each row measures its whole directory.
@Suite struct WPTNotRunYetTests {
  static let suiteFolder = Test262.packageRoot.appending(
    path: "Suites/wpt", directoryHint: .isDirectory)

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "common", "ecmascript", "import-maps", "interfaces", "js", "resources", "wasm",
  ]

  @Test func reportsECMAScript() async throws {
    try await Self.report(directory: "ecmascript", row: "wpt ecmascript", spec: "ecmascript")
  }

  /// Import maps belong to JSModules (J10), which has no package yet. HTML defines them.
  @Test func reportsImportMaps() async throws {
    try await Self.report(directory: "import-maps", row: "wpt import-maps", spec: "html")
  }

  @Test func reportsJS() async throws {
    try await Self.report(directory: "js", row: "wpt js", spec: "ecmascript")
  }

  /// Every test of the directory runs WebAssembly through its JavaScript interface.
  @Test func reportsWasm() async throws {
    try await Self.report(directory: "wasm", row: "wpt wasm", spec: "wasm-js-api-2")
  }

  /// Skips every subtest of every test file in `directory`. A file the counter finds no subtest
  /// in still holds one test, so it is one case; a count that is only a lower bound still keeps
  /// the row from being complete. `spec` is the browser-specs shortname of the spec the row
  /// measures.
  static func report(directory: String, row: String, spec: String) async throws {
    let files = try WPTTestDirectory(
      path: directory, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders
    ).testFiles()
    let folders = PackageFolders(package: Test262.packageRoot)

    #expect(!files.isEmpty, "Run script/bootstrap to fetch web-platform-tests.")
    for file in files {
      let ratchet = Ratchet(
        row: ReportRow(
          name: row, area: .javaScript, suite: "wpt", path: file.path, spec: spec),
        folders: folders)
      try await ratchet.run(WPTSubtestCases(file: file)) { _ in
        .skip(.needsFeature("a browser host for JavaScript"))
      }
    }
  }
}
