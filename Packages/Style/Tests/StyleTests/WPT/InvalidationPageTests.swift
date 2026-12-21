import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The web-platform-tests `css/selectors/invalidation` files, run whole as
/// `SelectorsPageTests` runs its pages: each changes the DOM from its script (`classList`,
/// attributes, inserted and removed elements) and then reads `getComputedStyle()`.
///
/// `PageComputedStyle` styles the whole page on each read, so a change is always seen:
/// these files test that the right elements match after a change, which a full restyle
/// answers, not how little a browser restyles to get there.
struct InvalidationPageTests {
  static let folder = "css/selectors/invalidation"

  /// The folder's testharness files, as web-platform-tests' manifest finds them, but those
  /// `tooSlow` names. Its reftests need rendering, and are reported as not run yet.
  static let files: [String] = {
    let directory = WPTTestDirectory(
      path: folder, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    let testFiles = (try? directory.testFiles()) ?? []
    return testFiles.filter { (try? $0.kind()) == .testharness }.map(\.path)
      .filter { !tooSlow.contains($0) }.sorted()
  }()

  /// Files that do not finish in a minute, reported as not run yet: `has-complexity.html`
  /// styles a page of 50,000 elements under `:has()` rules, which it checks are not matched
  /// in quadratic time.
  static let tooSlow: Set<String> = [
    "css/selectors/invalidation/has-complexity.html"
  ]

  @Test func findsTheTestFiles() {
    #expect(Self.files.count > 50, "run script/bootstrap to fetch web-platform-tests")
  }

  @MainActor
  @Test(arguments: files)
  func pageMatchesExpectedFailures(path: String) throws {
    let page = TestharnessPage(path: path, root: ConformanceRatchet.suite)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: PageComputedStyle())
    let counted = try WPTSubtestCounter().count(
      WPTTestFile(
        path: path, suiteFolder: ConformanceRatchet.suite,
        fetchedFolders: ConformanceRatchet.fetchedFolders))
    let cases = SelectorsPageTests.cases(results, counted: counted)
    if CSS3SelectorsTests.isVerbose {
      for result in cases where result.outcome.isFailure {
        print("\(path): \(result.id): \(result.outcome)")
      }
    }
    let named = [path: cases.map { (name: $0.id, failed: $0.outcome.isFailure) }]
    try WPTRow.selectorsInvalidation.check(named)
  }
}
