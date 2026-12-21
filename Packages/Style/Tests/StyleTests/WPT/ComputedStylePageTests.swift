import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The web-platform-tests files of `css-cascade`, `css-color`, `css-contain`, and
/// `css-values` that check the cascade and computed values through `getComputedStyle()`,
/// run whole as a browser would, the way `SelectorsPageTests` runs `css/selectors` pages:
/// through `WPTTestharness` in JavaScriptCore, with `Selectors` and this package's
/// `getComputedStyle()` (`PageComputedStyle`).
///
/// A file is listed when the page runs and some of its subtests pass for what they check.
/// Files whose subtests would pass only because a feature is missing (a custom property or
/// an unsupported function reading as empty, an `@scope` rule that never applies) are left
/// for when the feature lands.
struct ComputedStylePageTests {
  static let files: [String] = [
    "css/css-cascade/duplicate-stylesheets.html",
    "css/css-cascade/important-vs-inline-001.html",
    "css/css-cascade/important-vs-inline-002.html",
    "css/css-cascade/inherit-initial.html",
    "css/css-cascade/layer-counter-style-override.html",
    "css/css-cascade/layers-basic.html",
    "css/css-cascade/presentational-hints-cascade.html",
    "css/css-cascade/revert-rule-important.html",
    "css/css-cascade/revert-val-004.html",
    "css/css-cascade/revert-val-005.html",
    "css/css-cascade/revert-val-011.html",
    "css/css-color/color-initial-canvastext.html",
    "css/css-color/computed-color.html",
    "css/css-color/light-dark-currentcolor-in-color.html",
    "css/css-color/system-color-compute.html",
    "css/css-color/system-color-support.html",
    "css/css-contain/contain-chrome-thcrash-001.html",
    "css/css-values/absolute-length-units-001.html",
    "css/css-values/calc-parentheses.html",
    "css/css-values/calc-rgb-percent-001.html",
    "css/css-values/font-relative-length.html",
    "css/css-values/getComputedStyle-border-radius-001.html",
    "css/css-values/lh-unit-005.html",
    "css/css-values/rem-unit-root-element.html",
    "css/css-values/rlh-on-root-lengths.html",
  ]

  /// The listed files in `directory`, from the root of the checkout.
  static func files(in directory: String) -> Set<String> {
    Set(files.filter { $0.hasPrefix(directory + "/") })
  }

  @MainActor
  @Test(arguments: files)
  func pageMatchesExpectedFailures(path: String) throws {
    let row = try #require(WPTRow.all.first { path.hasPrefix($0.directory + "/") })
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
    try row.check([path: cases.map { (name: $0.id, failed: $0.outcome.isFailure) }])
  }
}
