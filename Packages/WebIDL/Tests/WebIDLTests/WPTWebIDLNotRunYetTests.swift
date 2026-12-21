import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// web-platform-tests' `webidl` directory, which tests the Web IDL ECMAScript binding rules
/// (exceptions, conversions, legacy extended attributes). Its tests need generated bindings and
/// a script engine, so every subtest of every test file is skipped, and the "wpt webidl" row
/// measures the whole directory.
@Suite struct WPTWebIDLNotRunYetTests {
  static let directory = "webidl"
  static let row = "wpt webidl"
  static let suiteFolder = Suite.root.appending(path: "wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "interfaces", "resources", "webidl"]

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(path: directory, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
      .testFiles()
  }

  /// A file's cases are the subtests counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound still
  /// keeps the row from being complete.
  @Test func reportsEveryFileNotRunYet() async throws {
    let files = try Self.testFiles()

    #expect(!files.isEmpty)
    for file in files {
      let ratchet = Ratchet(
        row: ReportRow(
          name: Self.row, area: .javaScript, suite: "wpt", path: file.path, spec: "webidl"),
        folders: Suite.folders)
      try await ratchet.run(WPTSubtestCases(file: file)) { _ in
        .skip(.needsFeature("Web IDL bindings in a script engine"))
      }
    }
  }
}
