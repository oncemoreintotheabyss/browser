import ConformanceRunner
import Foundation
import Selectors
import Testing
import WPTSubtests

/// web-platform-tests `css/selectors/parsing/`, run from the pinned
/// checkout. Each file's subtests are calls to helpers with literal
/// arguments (`test_valid_selector`, `test_invalid_selector`, and a few of
/// the files' own), which ``TestScript`` reads without running the script;
/// ``SelectorParsingCase`` then does what each helper does, with
/// `SelectorParser` in place of `querySelector` and `insertRule`.
struct WPTSelectorParsingTests {
  static let folder = "css/selectors/parsing"

  static let files: [String] = {
    let directory = WPTTestDirectory(
      path: folder, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    // A file with a `test()` that queries its page is run with the
    // matching files instead.
    return ((try? directory.testFiles()) ?? []).map(\.path)
      .filter { !WPTSelectorMatchingTests.files.contains($0) }
  }()

  @Test func filesExist() {
    #expect(!Self.files.isEmpty, "run script/bootstrap to fetch web-platform-tests")
  }

  @Test(arguments: files)
  func parsingFile(path: String) throws {
    let file = WPTTestFile(
      path: path, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    let script = try file.scripts().filter { $0.path == path }.compactMap(\.source)
      .joined(separator: "\n")
    let cases = TestScript(script).helperCalls(SelectorParsingCase.helpers)
      .flatMap(SelectorParsingCase.cases(for:))

    // The reader ignores calls it does not know, so check that it found
    // every subtest testharness.js would register.
    let counted = try WPTSubtestCounter().count(file)
    let names = cases.map(\.name)
    #expect(
      names.count == counted.count, "\(path): found \(names.count) of \(counted.count) subtests")
    let countedNames = counted.names.filter { !$0.isEmpty }.map { $0.replacing("\n", with: "\\n") }
    #expect(Set(countedNames).subtracting(names).isEmpty, "\(path): subtests not found")

    let results = cases.map { testCase in
      CaseResult(
        id: testCase.name,
        outcome: testCase.problem().map { .fail(expected: "pass", actual: $0) } ?? .pass)
    }
    try ConformanceRatchet.check(path: path, results: results)
  }
}
