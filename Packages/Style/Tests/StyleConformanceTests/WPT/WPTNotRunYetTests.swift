import Testing

/// The rest of each web-platform-tests directory Style reports: every test
/// file no ratchet here runs (most are reftests, which need rendering, or
/// check the CSSOM), reported as not run yet with its subtests counted, so
/// each row measures its whole directory.
@Suite struct WPTNotRunYetTests {
  struct NotRun: Sendable, CustomTestStringConvertible {
    var row: WPTRow
    var path: String

    var testDescription: String { path }
  }

  /// The test files not run, one argument each, so that they are counted
  /// in parallel: counting runs each file in JavaScriptCore.
  static let filesNotRun: [NotRun] = WPTRow.all.flatMap { row in
    let reported = (try? row.filesReported()) ?? []
    let files = (try? row.testFiles()) ?? []
    return files.subtracting(reported).sorted().map { NotRun(row: row, path: $0) }
  }

  @Test(arguments: WPTRow.all.map(\.name))
  func everyFileReportedIsATestFile(name: String) throws {
    let row = try #require(WPTRow.all.first { $0.name == name })
    let paths = try row.testFiles()
    let notTestFiles = try row.filesReported().subtracting(paths).sorted()

    #expect(!paths.isEmpty, "run script/bootstrap to fetch web-platform-tests")
    #expect(notTestFiles == [])
  }

  /// The rest of `css/selectors/i18n` is `Selectors`' row.
  @Test
  func selectorsLangRowHasOnlyTheLangFiles() throws {
    let paths = try WPTRow.selectorsLang.testFiles()
    let otherFiles = paths.filter {
      !$0.hasPrefix("css/selectors/i18n/css3-selectors-lang-")
    }

    #expect(!paths.isEmpty)
    #expect(otherFiles == [])
  }

  @Test(arguments: filesNotRun)
  func reportsAFileNotRunYet(file: NotRun) async throws {
    try await file.row.reportNotRun(file.path)
  }
}
