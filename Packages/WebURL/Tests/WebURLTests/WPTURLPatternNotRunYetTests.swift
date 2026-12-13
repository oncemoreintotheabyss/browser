import Testing
import WPTSubtests

/// Web-platform-tests' `urlpattern` directory, for the URL Pattern Standard:
/// nothing here runs it yet, so every test file is reported as not run yet
/// with its subtests counted, and the "wpt urlpattern" row measures the whole
/// suite.
@Suite struct WPTURLPatternNotRunYetTests {
  static let directory = WPTTestDirectory(
    path: "urlpattern",
    suiteFolder: ConformanceSuite.packageDirectory.appending(
      path: "Suites/wpt", directoryHint: .isDirectory)
  )

  @Test func reportsEveryTestFile() throws {
    let files = try Self.directory.testFiles()
    let counter = WPTSubtestCounter()

    #expect(!files.isEmpty)
    for file in files {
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
