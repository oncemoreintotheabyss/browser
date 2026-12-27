import Testing
import WPTSubtests

/// Web-platform-tests' `urlpattern` directory, for the URL Pattern Standard:
/// every test file that no ratchet here runs is reported as not run yet
/// with its subtests counted, so the "wpt urlpattern" row measures the whole
/// suite.
@Suite struct WPTURLPatternNotRunYetTests {
  /// The test files `URLPatternPageTests` and `URLPatternServedPageTests`
  /// run whole.
  static let runHere: Set<String> = [
    "urlpattern/urlpattern-compare.tentative.any.js",
    "urlpattern/urlpattern-compare.tentative.https.any.js",
    "urlpattern/urlpattern-constructor.any.js",
    "urlpattern/urlpattern-detached-frame-regexp.html",
    "urlpattern/urlpattern-empty-regexp-group.html",
    "urlpattern/urlpattern-generate.tentative.any.js",
    "urlpattern/urlpattern-hasregexpgroups.any.js",
    "urlpattern/urlpattern.any.js",
    "urlpattern/urlpattern.https.any.js",
  ]

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "interfaces", "resources", "tools", "urlpattern"]

  static let directory = WPTTestDirectory(
    path: "urlpattern",
    suiteFolder: ConformanceSuite.packageDirectory.appending(
      path: "Suites/wpt", directoryHint: .isDirectory),
    fetchedFolders: fetchedFolders
  )

  @Test func everyFileRunHereIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(Self.runHere.isSubset(of: paths))
  }

  @Test func reportsEveryOtherTestFile() throws {
    let files = try Self.directory.testFiles()
    let counter = WPTSubtestCounter()

    #expect(!files.isEmpty)
    for file in files where !Self.runHere.contains(file.path) {
      // A file the counter finds no subtest in still holds one test; a
      // count that is only a lower bound still keeps the row from being
      // complete.
      let count = max(1, try counter.count(file).count)
      try ConformanceRatchet(
        upstreamFile: String(file.path.dropFirst("urlpattern/".count)), directory: "urlpattern",
        reportName: "wpt urlpattern"
      ).verify([], upstreamTotal: count)
    }
  }
}
