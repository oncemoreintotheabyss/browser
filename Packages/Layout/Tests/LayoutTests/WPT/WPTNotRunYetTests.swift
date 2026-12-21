import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `css/css-flexbox`: every test file that is not one of the
/// check-layout pages `FlexboxConformanceTests` runs (mostly reftests, which need rendering),
/// reported as skipped subtest by subtest, so the "wpt css-flexbox" row measures the
/// whole suite.
@Suite struct WPTNotRunYetTests {
  /// The test files not run, one argument each, so that they are counted in parallel:
  /// counting runs each file in JavaScriptCore.
  static let filesNotRun: [String] = {
    let ratchet = FlexboxConformanceTests.ratchet
    let pagesRun = Set(((try? ratchet.pages()) ?? []).map { "\(ratchet.path)/\($0)" })
    let files = try? WPTTestDirectory(
      path: ratchet.path, suiteFolder: ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders
    ).testFiles()
    return (files ?? []).map(\.path).filter { !pagesRun.contains($0) }
  }()

  @Test func findsTheTestFiles() {
    #expect(Self.filesNotRun.count > 100)
  }

  /// Every subtest the counter finds is skipped. A file it finds no subtest in still holds one
  /// test, as a reftest does; a count that is only a lower bound still keeps the row from being
  /// complete.
  @Test(arguments: filesNotRun)
  func reportsAFileNotRunYet(path: String) async throws {
    let file = WPTTestFile(
      path: path, suiteFolder: FlexboxConformanceTests.ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders)
    let row = ReportRow(
      name: "wpt css-flexbox", area: .css, suite: "wpt", path: path, spec: "css-flexbox-1")
    try await Ratchet(row: row).run(WPTSubtestCases(file: file)) { _ in
      .skip(.other("not ported: most are reftests, which RenderPage runs"))
    }
  }
}
