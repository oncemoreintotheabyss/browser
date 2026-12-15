import ConformanceRunner
import Foundation
import Testing

/// The ratchet for the web-platform-tests pages of `html/syntax/parsing-html-fragments` that
/// test the fragment parsing algorithm through `innerHTML`, ported subtest by subtest to
/// `Tests/Fixtures/WPT/html/syntax/parsing-html-fragments/<page>.json`. A subtest either
/// passes or is listed in
/// `Tests/ExpectedFailures/wpt/html/syntax/parsing-html-fragments/<page>.txt`, by name.
///
/// The results go to the row `DocumentLoader` reports the rest of the folder under.
@Suite struct WPTFragmentParsingTests {
  static let folderPath = "html/syntax/parsing-html-fragments"

  static let fixtureFolder = ExpectedFailureList.packageFolder.appending(
    path: "Tests/Fixtures/WPT/\(folderPath)")

  static let suiteFolder = ExpectedFailureList.packageFolder.appending(
    path: "Suites/wpt/\(folderPath)")

  /// The upstream pages ported, such as `tokenizer-modes-001.html`.
  static let pageNames: [String] = {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: fixtureFolder.path())) ?? []
    return names.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(".json".count)) }
      .sorted()
  }()

  @Test func everyPortedPageIsUpstream() {
    #expect(!Self.pageNames.isEmpty)
    for page in Self.pageNames {
      let url = Self.suiteFolder.appending(path: page)
      #expect(FileManager.default.fileExists(atPath: url.path()), "\(page): run script/bootstrap")
    }
  }

  @Test(arguments: pageNames)
  func conformance(page: String) throws {
    let cases = try WPTFragmentCase.File.load(
      from: Self.fixtureFolder.appending(path: "\(page).json"))
    let results = cases.map { testCase in
      let mismatch = testCase.mismatch()
      return CaseResult(
        id: testCase.name,
        outcome: mismatch.map { .fail(expected: "what the page asserts", actual: $0) } ?? .pass)
    }
    let row = ReportRow(
      name: "wpt \(Self.folderPath)", area: .html, suite: "wpt",
      path: "\(Self.folderPath)/\(page)", spec: "html")
    let folders = PackageFolders(package: ExpectedFailureList.packageFolder)
    try Ratchet(row: row, folders: folders).check(results)
  }
}
