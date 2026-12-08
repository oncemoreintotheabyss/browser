import Foundation
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `encoding` directory: every test file no
/// ratchet here runs, reported as not run yet with its subtests counted, so
/// the "wpt encoding" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  static let directory = WPTTestDirectory(
    path: "encoding",
    suiteFolder: Fixtures.packageRoot.appending(path: "Suites/wpt", directoryHint: .isDirectory)
  )

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(WPTFilesRun.paths.subtracting(paths).isEmpty)
  }

  @Test func reportsEveryOtherTestFile() throws {
    let counter = WPTSubtestCounter()
    for file in try Self.directory.testFiles() where !WPTFilesRun.paths.contains(file.path) {
      let count = try counter.count(file)
      try ConformanceResult(
        name: "wpt encoding",
        area: .urlAndEncoding,
        suite: "wpt",
        path: file.path,
        passing: 0,
        total: 0,
        // A file the counter finds no subtest in still holds one test; a
        // count that is only a lower bound still keeps the row from being
        // complete.
        upstreamTotal: max(1, count.count),
        expectedFailures: 0
      ).write()
    }
  }
}
