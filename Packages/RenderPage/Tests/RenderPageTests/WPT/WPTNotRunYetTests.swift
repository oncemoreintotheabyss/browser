import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of each web-platform-tests directory the package reports: every test file the
/// reftest ratchet does not run (the reftests outside its folders, and testharness.js files,
/// which need scripts), reported as not run yet, one record per directory, so that the rows
/// measure the whole directory.
@Suite struct WPTNotRunYetTests {
  /// The directories reported whole, each in the row `ReftestConformanceTests.rowNames` names,
  /// for the spec `ReftestConformanceTests.specs` names.
  static let directories = [
    "css/CSS2"
  ]

  @Test func findsTheTestFiles() throws {
    let cases = try WPTDirectoryCases(directory: directory("css/CSS2")).cases()

    #expect(cases.count > 8_000, "run script/bootstrap to fetch web-platform-tests")
  }

  @Test(arguments: directories)
  func reportsTheTestsNotRunYet(directory path: String) async throws {
    let name = try #require(ReftestConformanceTests.rowNames[path])
    let row = ReportRow(
      name: name, area: .css, suite: "wpt", path: path, spec: ReftestConformanceTests.specs[path])
    let notRun = WPTDirectoryCases(directory: directory(path), excluding: try Self.reftestsRun())
    try await Ratchet(row: row).run(notRun) { _ in
      .skip(.other("not run yet: a reftest outside the folders the ratchet runs, or scripted"))
    }
  }

  private func directory(_ path: String) -> WPTTestDirectory {
    WPTTestDirectory(
      path: path, suiteFolder: ReftestConformanceTests.suiteRoot,
      fetchedFolders: ReftestConformanceTests.fetchedFolders)
  }

  /// The reftests the ratchet reports, run or skipped, by their paths from the checkout's root.
  static func reftestsRun() throws -> Set<String> {
    Set(try ReftestConformanceTests.folders.flatMap(ReftestConformanceTests.reftests).map(\.path))
  }
}
