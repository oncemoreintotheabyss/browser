import Testing
import WPTSubtests

/// The rest of web-platform-tests' `css/css-flexbox`: every test file that is not one of the
/// check-layout pages `FlexboxConformanceTests` runs (mostly reftests, which need rendering),
/// reported as not run yet with its subtests counted, so the "wpt css-flexbox" row measures the
/// whole suite.
@Suite struct WPTNotRunYetTests {
  /// The test files not run, one argument each, so that they are counted in parallel:
  /// counting runs each file in JavaScriptCore.
  static let filesNotRun: [String] = {
    let directory = FlexboxConformanceTests.path
    let pagesRun = Set(
      ((try? FlexboxConformanceTests.checkLayoutPages()) ?? []).map { "\(directory)/\($0)" })
    let files = try? WPTTestDirectory(
      path: directory, suiteFolder: FlexboxConformanceTests.suiteRoot
    ).testFiles()
    return (files ?? []).map(\.path).filter { !pagesRun.contains($0) }
  }()

  @Test func findsTheTestFiles() {
    #expect(Self.filesNotRun.count > 100)
  }

  /// A file the counter finds no subtest in still holds one test, as a reftest does; a count
  /// that is only a lower bound still keeps the row from being complete.
  @Test(arguments: filesNotRun)
  func reportsAFileNotRunYet(path: String) throws {
    let file = WPTTestFile(path: path, suiteFolder: FlexboxConformanceTests.suiteRoot)
    let count = try WPTSubtestCounter().count(file)
    try ConformanceResult(
      name: "wpt css-flexbox", area: .css, suite: "wpt", path: path,
      passing: 0, total: 0, upstreamTotal: max(1, count.count), expectedFailures: 0
    ).write()
  }
}
