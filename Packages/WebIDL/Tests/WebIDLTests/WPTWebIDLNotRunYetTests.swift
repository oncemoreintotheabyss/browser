import Foundation
import Testing
import WPTSubtests

/// web-platform-tests' `webidl` directory, which tests the Web IDL ECMAScript binding rules
/// (exceptions, conversions, legacy extended attributes). Its tests need generated bindings and
/// a script engine, so every test file is reported as not run yet with its subtests counted, and
/// the "wpt webidl" row measures the whole directory.
@Suite struct WPTWebIDLNotRunYetTests {
  static let directory = "webidl"
  static let row = "wpt webidl"
  static let suiteFolder = Suite.root.appending(path: "wpt")

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
  }

  /// The subtests upstream has in a file, counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound
  /// still keeps the row from being complete.
  static func upstreamTotal(of file: WPTTestFile) throws -> Int {
    max(1, try WPTSubtestCounter().count(file).count)
  }

  @Test func reportsEveryFileNotRunYet() throws {
    let files = try Self.testFiles()

    #expect(!files.isEmpty)
    for file in files {
      try ConformanceResult(
        name: Self.row,
        area: .javaScript,
        suite: "wpt",
        path: file.path,
        passing: 0,
        total: 0,
        upstreamTotal: try Self.upstreamTotal(of: file),
        expectedFailures: 0
      ).write()
    }
  }
}
