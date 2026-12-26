import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `css/css-grid`: every test file that is not one of the
/// check-layout pages `GridConformanceTests` runs, nor in `parsing`, which Style runs and reports
/// in its row of the same name, reported as skipped, so that the rows measure the whole suite
/// once between them. Reftests are here too: RenderPage does not run this directory yet.
///
/// Each subfolder is one record, WPTSubtests' `WPTDirectoryCases` less the check-layout pages;
/// each test file directly in `css/css-grid` is a record of its own, since the ratchet's record
/// has the directory's path.
@Suite struct GridNotRunYetTests {
  static let reason = "not run yet: reftests, scripted pages, and crash tests"

  /// The folders left out: Style's, and those that hold no tests.
  static let foldersLeftOut = ["parsing", "reference", "support"]

  static var directory: WPTTestDirectory {
    let ratchet = GridConformanceTests.ratchet
    return WPTTestDirectory(
      path: ratchet.path, suiteFolder: ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders)
  }

  /// The check-layout pages the ratchet runs, by their paths in the suite.
  static let pagesRun: Set<String> = {
    let ratchet = GridConformanceTests.ratchet
    return Set(((try? ratchet.pages()) ?? []).map { "\(ratchet.path)/\($0)" })
  }()

  /// The test files not run, by their paths in the suite.
  static let filesNotRun: [String] = {
    ((try? directory.testFiles()) ?? []).map(\.path).filter { !pagesRun.contains($0) }
  }()

  /// The subfolders whose files are reported, by their paths in the suite.
  static let subfolders: [String] = {
    let prefix = GridConformanceTests.ratchet.path + "/"
    let names = filesNotRun.compactMap { path -> String? in
      let parts = path.dropFirst(prefix.count).split(separator: "/")
      return parts.count > 1 ? String(parts[0]) : nil
    }
    return Set(names).subtracting(foldersLeftOut).sorted().map { prefix + $0 }
  }()

  /// The test files directly in `css/css-grid`.
  static let topLevelFiles: [String] = {
    let prefix = GridConformanceTests.ratchet.path + "/"
    return filesNotRun.filter { !$0.dropFirst(prefix.count).contains("/") }
  }()

  @Test func findsTheTestFiles() {
    #expect(Self.subfolders.count > 5)
    #expect(Self.topLevelFiles.count > 50)
  }

  @Test(arguments: subfolders)
  func reportsAFolderNotRunYet(path: String) async throws {
    let folder = WPTTestDirectory(
      path: path, suiteFolder: GridConformanceTests.ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders)
    let row = ReportRow(
      name: "wpt css-grid", area: .css, suite: "wpt", path: path, spec: "css-grid-2")
    let cases = WPTDirectoryCases(directory: folder, excluding: Self.pagesRun)
    try await Ratchet(row: row).run(cases) { _ in .skip(.other(Self.reason)) }
  }

  @Test(arguments: topLevelFiles)
  func reportsAFileNotRunYet(path: String) async throws {
    let file = WPTTestFile(
      path: path, suiteFolder: GridConformanceTests.ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders)
    let row = ReportRow(
      name: "wpt css-grid", area: .css, suite: "wpt", path: path, spec: "css-grid-2")
    try await Ratchet(row: row).run(WPTSubtestCases(file: file)) { _ in .skip(.other(Self.reason)) }
  }
}
