import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The rest of web-platform-tests' folders whose rows this package reports: every test file in
/// them no ratchet here runs, reported as not run yet with its subtests counted, so each row
/// measures its whole folder. `encoding` is the Encoding Standard's folder, which TextEncoding
/// reports; the few files of it this package runs are reported here, and only those.
@Suite struct WPTNotRunYetTests {
  static let folders = [
    "html/syntax/charset",
    "html/syntax/parsing-html-fragments",
    "html/syntax/xmldecl",
  ]

  /// The upstream test files a ratchet here checks: the ported ones, the charset reftests (every
  /// page at the top of the charset folder), and the three XML declaration pages.
  static let filesRun: Set<String> = {
    let folder = WPTPortedTests.folder.path(percentEncoded: false)
    let ported = WPTPortedTests.files.map { url in
      String(url.path(percentEncoded: false).dropFirst(folder.count).dropLast(".json".count))
        .trimmingPrefix("/")
    }
    let reftests = (WPTPageTests.reftests + WPTPageTests.inheritancePages).map {
      "\(WPTPageTests.charsetFolder)/\($0)"
    }
    let declarations = (WPTPageTests.declarationPages + [WPTPageTests.trickledPage]).map {
      "html/syntax/xmldecl/\($0)"
    }
    return Set(ported.map(String.init) + reftests + declarations)
  }()

  /// The `innerHTML` pages DocumentParser runs as fragment parses and reports, with their whole
  /// subtest counts, under the same row: counting them here too would count them twice.
  static let reportedByDocumentParser: Set<String> = [
    "html/syntax/parsing-html-fragments/fragment-parse-form-in-template-001.html",
    "html/syntax/parsing-html-fragments/fragment-parse-form-in-template-002.html",
    "html/syntax/parsing-html-fragments/fragment-parse-form-owner-001.html",
    "html/syntax/parsing-html-fragments/tokenizer-modes-001.html",
  ]

  static let suiteFolder = WPTConformance.suiteFolder

  static func testFiles() throws -> [String] {
    try folders.flatMap { folder in
      try WPTTestDirectory(
        path: folder, suiteFolder: suiteFolder, fetchedFolders: WPTConformance.fetchedFolders
      ).testFiles().map(\.path)
    }
  }

  static func filesNotRunYet() throws -> [String] {
    try testFiles().filter { !filesRun.contains($0) && !reportedByDocumentParser.contains($0) }
  }

  @Test func everyFileRunIsATestFile() throws {
    let encoding = try WPTTestDirectory(
      path: "encoding", suiteFolder: Self.suiteFolder,
      fetchedFolders: WPTConformance.fetchedFolders
    ).testFiles().map(\.path)
    let paths = Set(try Self.testFiles() + encoding)

    #expect(Self.filesRun.count >= 30)
    #expect(Self.filesRun.subtracting(paths).sorted() == [])
  }

  @Test func leavesTheFragmentParsesToDocumentParser() throws {
    let notRunYet = Set(try Self.filesNotRunYet())

    #expect(Self.reportedByDocumentParser.count == 4)
    #expect(Self.reportedByDocumentParser.isSubset(of: Set(try Self.testFiles())))
    #expect(notRunYet.isDisjoint(with: Self.reportedByDocumentParser))
  }

  /// Each subtest is a skip: these files need their scripts run. A file the counter finds no
  /// subtest in still holds one test (`WPTSubtestCases` names it by its path).
  @Test func reportsEveryFileNotRunYet() async throws {
    for path in try Self.filesNotRunYet() {
      let file = WPTTestFile(
        path: path, suiteFolder: Self.suiteFolder, fetchedFolders: WPTConformance.fetchedFolders)
      let ratchet = Ratchet(row: WPTConformance.row(path), folders: WPTConformance.folders)
      try await ratchet.run(WPTSubtestCases(file: file)) { _ in .skip(.needsScripting) }
    }
  }
}
