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
    var failures: [String] = []
    var mismatches: [String] = []
    for testCase in cases {
      if let mismatch = testCase.mismatch() {
        failures.append(testCase.name)
        mismatches.append("\(testCase.name): \(mismatch)")
      }
    }
    print("wpt \(Self.folderPath)/\(page): \(cases.count - failures.count)/\(cases.count) passing")
    if ExpectedFailureList.isShowingFailures {
      print(mismatches.joined(separator: "\n"))
    }

    let list = ExpectedFailureList(suitePath: "wpt/\(Self.folderPath)", fileName: page)
    try ConformanceResult(
      name: "wpt \(Self.folderPath)",
      area: .urlAndEncoding,
      suite: "wpt",
      path: "\(Self.folderPath)/\(page)",
      passing: cases.count - failures.count,
      total: cases.count,
      upstreamTotal: cases.count,
      expectedFailures: list.read().count
    ).write()
    if ExpectedFailureList.isUpdating {
      try list.write(failures)
      return
    }
    let expected = list.read()
    let unexpectedFailures = zip(failures, mismatches).filter { !expected.contains($0.0) }.map(\.1)
    let unexpectedPasses = expected.subtracting(failures).sorted()
    #expect(unexpectedFailures.isEmpty, "\(page): failing but not expected to")
    #expect(unexpectedPasses.isEmpty, "\(page): passing, so remove from \(list.url.path())")
  }
}
