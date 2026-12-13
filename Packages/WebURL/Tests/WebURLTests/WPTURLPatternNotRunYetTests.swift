import Testing
import WPTSubtests

/// Web-platform-tests' `urlpattern` directory, for the URL Pattern Standard:
/// every test file that no data-driven ratchet here runs is reported as not
/// run yet with its subtests counted, so the "wpt urlpattern" row measures
/// the whole suite.
@Suite struct WPTURLPatternNotRunYetTests {
  /// The test files `URLPatternConformanceTests` runs through the data file
  /// they read, and those `URLPatternPortedConformanceTests` ports.
  static let runThroughTheirData: Set<String> = [
    "urlpattern/urlpattern-constructor.any.js",
    "urlpattern/urlpattern-empty-regexp-group.html",
    "urlpattern/urlpattern-hasregexpgroups.any.js",
    "urlpattern/urlpattern.any.js",
    "urlpattern/urlpattern.https.any.js",
  ]

  static let directory = WPTTestDirectory(
    path: "urlpattern",
    suiteFolder: ConformanceSuite.packageDirectory.appending(
      path: "Suites/wpt", directoryHint: .isDirectory)
  )

  @Test func everyFileRunThroughItsDataIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(Self.runThroughTheirData.isSubset(of: paths))
  }

  @Test func reportsEveryOtherTestFile() throws {
    let files = try Self.directory.testFiles()
    let counter = WPTSubtestCounter()

    #expect(!files.isEmpty)
    for file in files where !Self.runThroughTheirData.contains(file.path) {
      let count = try counter.count(file)
      try ConformanceResult(
        name: "wpt urlpattern",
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
