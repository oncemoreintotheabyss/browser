import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import PageStyle
import Testing
import WPTSubtests
import WPTTestharness

/// The web-platform-tests `css/selectors` files that check matching through computed style
/// on a page their scripts never change, run as a browser would.
///
/// Each page runs through `WPTTestharness`: parsed by `DocumentParser`, its scripts run in
/// JavaScriptCore with the DOM bindings and upstream's `testharness.js`, its selectors
/// parsed and matched by `Selectors` (`PageSelectors`), and `getComputedStyle()` answered
/// by this package (`PageComputedStyle`). A subtest `WPTSubtestCounter` counts beyond those
/// the page registered (its script stopped first) fails, so a file's total does not shrink.
struct SelectorsPageTests {
  static let files: [String] = [
    "css/selectors/attribute-selectors/attribute-case/xhtml-mixed-case-attribute-ancestor.xhtml",
    "css/selectors/class-selector-escape-exclamation.html",
    "css/selectors/forgiving-selector-list-comma-in-block.html",
    "css/selectors/has-specificity.html",
    "css/selectors/has-where-computed.html",
    "css/selectors/hash-collision.html",
    "css/selectors/i18n/lang-pseudo-class-empty-attribute.xhtml",
    "css/selectors/is-nested.html",
    "css/selectors/is-specificity.html",
    "css/selectors/is-where-error-recovery.html",
    "css/selectors/is-where-pseudo-classes.html",
    "css/selectors/not-specificity.html",
    "css/selectors/nth-last-child-invalid.html",
    "css/selectors/placeholder-shown.html",
    "css/selectors/selectors-attr-many-2.html",
    "css/selectors/x-pseudo-element.html",
  ]

  @MainActor
  @Test(arguments: files)
  func pageMatchesExpectedFailures(path: String) throws {
    let page = TestharnessPage(path: path, root: ConformanceRatchet.suite)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
      computedStyle: PageComputedStyle(environment: .wptPage))
    let counted = try WPTSubtestCounter().count(
      WPTTestFile(
        path: path, suiteFolder: ConformanceRatchet.suite,
        fetchedFolders: ConformanceRatchet.fetchedFolders))
    let cases = Self.cases(results, counted: counted)
    if CSS3SelectorsTests.isVerbose {
      for result in cases where result.outcome.isFailure {
        print("\(path): \(result.id): \(result.outcome)")
      }
    }
    let named = [path: cases.map { (name: $0.id, failed: $0.outcome.isFailure) }]
    try WPTRow.selectorsPages.check(named)
  }

  /// Every case of the file, by a name that fits on one line: the subtests the page ran,
  /// the harness when it did not complete cleanly, and, as errors, the subtests the
  /// counter finds beyond those the page registered.
  static func cases(_ results: TestharnessResults, counted: WPTSubtestCount) -> [CaseResult] {
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = unregisteredNames(counted.names, registered: results.subtests).map { name in
      // testharness.js names a test that has no name after the page's title, which the
      // counter's stand-in document does not have.
      CaseResult(id: name.isEmpty ? "(unnamed)" : name, outcome: .error("not registered"))
    }
    return (run + notRegistered).map {
      CaseResult(id: $0.id.replacing("\n", with: "\\n"), outcome: $0.outcome)
    }
  }

  /// The counted names the page did not register, as many as it registered fewer subtests
  /// than were counted: a page that skips some tests names the ones it skipped.
  static func unregisteredNames(
    _ counted: [String], registered: [TestharnessResults.Subtest]
  ) -> [String] {
    var remaining = Dictionary(registered.map { ($0.name, 1) }, uniquingKeysWith: +)
    var missing: [String] = []
    for name in counted {
      if let count = remaining[name], count > 0 {
        remaining[name] = count - 1
      } else {
        missing.append(name)
      }
    }
    return Array(missing.prefix(max(0, counted.count - registered.count)))
  }
}
