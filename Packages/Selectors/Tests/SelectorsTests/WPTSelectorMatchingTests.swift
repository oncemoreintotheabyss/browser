import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The web-platform-tests `css/selectors` files that check matching with
/// `querySelector()`, `querySelectorAll()`, `matches()`, or `closest()`,
/// run from the pinned checkout.
///
/// Each page runs through `WPTTestharness`: parsed by `DocumentParser`, its
/// scripts run in JavaScriptCore with the DOM bindings, selectors parsed and
/// matched by this package, and judged by upstream's own `testharness.js`.
/// A subtest `WPTSubtestCounter` counts that the page never registered (its
/// script stopped first) fails, so the file's total does not shrink.
struct WPTSelectorMatchingTests {
  static let files: [String] = [
    "css/selectors/attribute-selector-escape.html",
    "css/selectors/class-prefix-selector-has-matching.tentative.html",
    "css/selectors/class-prefix-selector-matching-quirks.tentative.html",
    "css/selectors/class-prefix-selector-matching.tentative.html",
    "css/selectors/class-prefix-selector-queryselector.tentative.html",
    "css/selectors/dir-selector-querySelector.html",
    "css/selectors/first-child.html",
    "css/selectors/has-argument-with-explicit-scope.html",
    "css/selectors/has-basic.html",
    "css/selectors/has-relative-argument.html",
    "css/selectors/heading.html",
    "css/selectors/is-where-basic.html",
    "css/selectors/is-where-not.html",
    "css/selectors/last-child.html",
    "css/selectors/missing-right-token.html",
    "css/selectors/parsing/parse-has-disallow-nesting-has-inside-has.html",
    "css/selectors/pseudo-enabled-disabled.html",
    "css/selectors/query/query-is.html",
    "css/selectors/query/query-where.html",
    "css/selectors/selector-after-font-family.html",
    "css/selectors/selectors-4/lang-singleton-subtag-matching.html",
  ]

  @MainActor
  @Test(arguments: files)
  func matchingFile(path: String) throws {
    let page = TestharnessPage(path: path, root: ConformanceRatchet.suite)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: PageSelectors(), computedStyle: NoComputedStyle())
    let counted = try WPTSubtestCounter().count(
      WPTTestFile(path: path, suiteFolder: ConformanceRatchet.suite))
    let cases = Self.cases(results, counted: counted)
    var failures: Set<String> = []
    for result in cases where result.outcome.isFailure {
      failures.insert(result.id)
      if ProcessInfo.processInfo.environment["SELECTORS_WPT_VERBOSE"] != nil {
        print("\(path): \(result.id): \(result.outcome)")
      }
    }
    try ConformanceRatchet.check(path: path, cases: cases.map(\.id), failures: failures)
  }

  /// Every case of the file, by a name that fits on one line: the subtests the page ran,
  /// the harness when it did not complete cleanly, and, as errors, the subtests the
  /// counter finds beyond those the page registered.
  static func cases(_ results: TestharnessResults, counted: WPTSubtestCount) -> [CaseResult] {
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map { name in
      CaseResult(id: name, outcome: .error("not registered"))
    }
    return (run + notRegistered).map { CaseResult(id: lineSafe($0.id), outcome: $0.outcome) }
  }

  /// A subtest's name with line breaks written as `\n`, so that it fits on
  /// one line of an expected-failure list.
  static func lineSafe(_ name: String) -> String {
    name.replacing("\n", with: "\\n")
  }
}
