import Testing
import WPTSubtests

/// The rest of web-platform-tests' `url` directory: every test file whose
/// subtests no data-driven ratchet here runs, reported as not run yet with
/// its subtests counted, so the "wpt url" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  /// The test files whose subtests the ratchets run through the data file
  /// they read: `url-constructor.any.js` reads `urltestdata.json` and
  /// `urltestdata-javascript-only.json`, and so on.
  static let runThroughTheirData: Set<String> = [
    "url/IdnaTestV2-removed.any.js",
    "url/IdnaTestV2.any.js",
    "url/percent-encoding.window.js",
    "url/toascii.window.js",
    "url/url-constructor.any.js",
    "url/url-origin.any.js",
    "url/url-setters-stripping.any.js",
    "url/url-setters.any.js",
  ]

  static let directory = WPTTestDirectory(
    path: "url",
    suiteFolder: ConformanceSuite.packageDirectory.appending(
      path: "Suites/wpt", directoryHint: .isDirectory)
  )

  @Test func everyFileRunThroughItsDataIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(Self.runThroughTheirData.isSubset(of: paths))
  }

  @Test func reportsEveryOtherTestFile() throws {
    let counter = WPTSubtestCounter()
    for file in try Self.directory.testFiles() where !Self.runThroughTheirData.contains(file.path) {
      let count = try counter.count(file)
      try ConformanceResult(
        name: "wpt url",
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
