import ConformanceRunner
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

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(
      path: directory, suiteFolder: WPTConformance.suiteFolder,
      fetchedFolders: WPTConformance.fetchedFolders
    ).testFiles()
  }

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.testFiles().map(\.path))

    #expect(Self.filesRun.subtracting(paths).isEmpty)
  }

  /// Each subtest is a skip: these files need their scripts run. A file the counter finds no
  /// subtest in still holds one test (`WPTSubtestCases` names it by its path).
  @Test func reportsEveryFileNotRunYet() async throws {
    for file in try Self.testFiles() where !Self.filesRun.contains(file.path) {
      try await WPTConformance.ratchet(file.path).run(WPTSubtestCases(file: file)) { _ in
        .skip(.needsScripting)
      }
    }
  }
}
