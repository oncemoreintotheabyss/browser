import Testing
import WPTSubtests

/// The test files of web-platform-tests' `mixed-content` and `upgrade-insecure-requests`
/// directories, none of which run here yet, reported as not run with their subtests counted,
/// so the rows measure the whole suites and not only the `spec.src.json` data.
@Suite struct WPTNotRunYetTests {
  static let directories = ["mixed-content", "upgrade-insecure-requests"]

  static let suiteFolder = Suite.url("wpt")

  /// The test files, one argument each, so that they are counted in parallel: counting runs
  /// each file in JavaScriptCore.
  static let files: [String] = directories.flatMap { directory in
    let files = try? WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
    return (files ?? []).map(\.path)
  }

  @Test func findsTheTestFiles() {
    #expect(Self.files.count > 100)
  }

  /// A file the counter finds no subtest in still holds one test; a count that is only a lower
  /// bound still keeps the row from being complete.
  @Test(arguments: files)
  func reportsAFileNotRunYet(path: String) throws {
    let file = WPTTestFile(path: path, suiteFolder: Self.suiteFolder)
    let count = try WPTSubtestCounter().count(file)
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    try ConformanceResult(
      name: "wpt \(directory)",
      area: .networking,
      suite: "wpt",
      path: path,
      passing: 0,
      total: 0,
      upstreamTotal: max(1, count.count),
      expectedFailures: 0
    ).write()
  }
}
