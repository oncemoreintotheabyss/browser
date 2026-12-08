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

  /// Files about decoding a document, which DocumentLoader ports and reports in its own
  /// "wpt encoding" row; left out here so the area counts each file once.
  static let filesDocumentLoaderRuns: Set<String> = [
    "encoding/bom-handling.html",
    "encoding/remove-only-one-bom.html",
    "encoding/sniffing.html",
    "encoding/utf-32-from-win1252.html",
    "encoding/utf-32.html",
  ]

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(WPTFilesRun.paths.subtracting(paths).isEmpty)
    #expect(Self.filesDocumentLoaderRuns.subtracting(paths).isEmpty)
  }

  @Test func reportsEveryOtherTestFile() throws {
    let counter = WPTSubtestCounter()
    let filesRun = WPTFilesRun.paths.union(Self.filesDocumentLoaderRuns)
    for file in try Self.directory.testFiles() where !filesRun.contains(file.path) {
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
