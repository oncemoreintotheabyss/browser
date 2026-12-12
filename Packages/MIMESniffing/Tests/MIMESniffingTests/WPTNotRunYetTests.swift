import Testing
import WPTSubtests

/// The rest of web-platform-tests' `mimesniff` directory: every test file no ratchet runs,
/// reported as not run yet with its subtests counted, so the "wpt mimesniff" row measures the
/// whole suite. At the pinned commit every file runs; a file a newer pin adds shows up here.
@Suite struct WPTNotRunYetTests {
  static let directory = "mimesniff"

  /// The upstream test files ported by hand and run, each with its subtests counted.
  /// `charset-parameter.window.js` runs in DocumentLoader, which reports it under this row.
  static let filesRun: Set<String> = [
    "mimesniff/media/media-sniff.window.js",
    "mimesniff/mime-types/charset-parameter.window.js",
    "mimesniff/mime-types/parsing.any.js",
    "mimesniff/sniffing/html-comment.tentative.window.js",
    "mimesniff/sniffing/html.window.js",
    "mimesniff/sniffing/mislabeled-binary-resource.tentative.window.js",
  ]

  static let suiteFolder = Ratchet.suites.appending(path: "wpt")

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
  }

  /// The subtests upstream has in a file, counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound
  /// still keeps the row from being complete.
  static func upstreamTotal(of path: String) throws -> Int {
    let count = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suiteFolder))
    return max(1, count.count)
  }

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.testFiles().map(\.path))

    #expect(Self.filesRun.subtracting(paths).isEmpty)
  }

  @Test func reportsEveryFileNotRunYet() throws {
    let paths = try Self.testFiles().map(\.path).filter { !Self.filesRun.contains($0) }

    for path in paths {
      try ConformanceResult(
        name: "wpt \(Self.directory)",
        area: .networking,
        suite: "wpt",
        path: path,
        passing: 0,
        total: 0,
        upstreamTotal: try Self.upstreamTotal(of: path),
        expectedFailures: 0
      ).write()
    }
  }
}
