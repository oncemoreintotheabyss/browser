import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `css/css-flexbox`: every test file that is neither one of
/// the check-layout pages `FlexboxConformanceTests` runs nor a reftest, which RenderPage runs
/// and reports in its row of the same name, nor in `parsing`, which Style runs and reports in
/// its row of the same name too, reported as skipped subtest by subtest, so that the rows measure
/// the whole suite once between them.
@Suite struct WPTNotRunYetTests {
  /// The folder of property files Style reports.
  static let styleFolder = "css/css-flexbox/parsing/"

  /// The test files not run, one argument each, so that they are counted in parallel:
  /// counting runs each file in JavaScriptCore.
  static let filesNotRun: [String] = {
    let ratchet = FlexboxConformanceTests.ratchet
    let pagesRun = Set(((try? ratchet.pages()) ?? []).map { "\(ratchet.path)/\($0)" })
    let files = try? WPTTestDirectory(
      path: ratchet.path, suiteFolder: ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders
    ).testFiles()
    return (files ?? []).filter { (try? $0.kind()) != .reftest }.map(\.path)
      .filter { !pagesRun.contains($0) && !$0.hasPrefix(styleFolder) }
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
      .skip(.other("not ported: scripted pages and crash tests"))
    }
  }
}
