import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The web-platform-tests files of `css-cascade`, `css-color`, `css-contain`,
/// `css-flexbox/parsing`, and `css-values` that check the cascade and computed values through `getComputedStyle()`,
/// run whole as a browser would, the way `SelectorsPageTests` runs `css/selectors` pages:
/// through `WPTTestharness` in JavaScriptCore, with `Selectors` and this package's
/// `getComputedStyle()` (`PageComputedStyle`).
///
/// A file is listed when the page runs and some of its subtests pass for what they check.
/// Files whose subtests would pass only because a feature is missing (a custom property or
/// an unsupported function reading as empty) are left for when the feature lands.
struct ComputedStylePageTests {
  static let files: [String] = [
    "css/css-cascade/duplicate-stylesheets.html",
    "css/css-cascade/important-vs-inline-001.html",
    "css/css-cascade/important-vs-inline-002.html",
    "css/css-cascade/important-vs-inline-003.html",
    "css/css-cascade/inherit-initial.html",
    "css/css-cascade/inline-style-background.html",
    "css/css-cascade/layer-counter-style-override.html",
    "css/css-cascade/layers-basic.html",
    "css/css-cascade/parsing/all-invalid.html",
    "css/css-cascade/parsing/all-valid.html",
    "css/css-cascade/presentational-hints-cascade.html",
    "css/css-cascade/revert-rule-basic.html",
    "css/css-cascade/revert-rule-important.html",
    "css/css-cascade/revert-rule-layer.html",
    "css/css-cascade/revert-rule-revert-layer.html",
    "css/css-cascade/revert-val-004.html",
    "css/css-cascade/revert-val-005.html",
    "css/css-cascade/revert-val-011.html",
    "css/css-cascade/scope-deep.html",
    "css/css-cascade/scope-implicit-remove-sheet.html",
    "css/css-cascade/scope-layer.html",
    "css/css-cascade/scope-media.html",
    "css/css-cascade/scope-overlapping-has.html",
    "css/css-cascade/scope-specificity.html",
    "css/css-cascade/scope-supports.html",
    "css/css-color/color-initial-canvastext.html",
    "css/css-color/color-mix-missing-components.html",
    "css/css-color/color-mix-variadic-computed-integration.html",
    "css/css-color/color-mix-variadic-invalidation.html",
    "css/css-color/computed-color.html",
    "css/css-color/inheritance.html",
    "css/css-color/light-dark-currentcolor-in-color.html",
    "css/css-color/light-dark-image.html",
    "css/css-color/system-color-compute.html",
    "css/css-color/system-color-consistency.html",
    "css/css-color/system-color-support.html",
    "css/css-contain/contain-chrome-thcrash-001.html",
    "css/css-contain/content-visibility/inheritance.html",
    "css/css-contain/content-visibility/parsing/content-visibility-computed.html",
    "css/css-contain/content-visibility/parsing/content-visibility-invalid.html",
    "css/css-contain/content-visibility/parsing/content-visibility-valid.html",
    "css/css-contain/inheritance.html",
    "css/css-contain/parsing/contain-computed-children.html",
    "css/css-flexbox/parsing/flex-basis-computed.html",
    "css/css-flexbox/parsing/flex-basis-invalid.html",
    "css/css-flexbox/parsing/flex-basis-valid.html",
    "css/css-flexbox/parsing/flex-computed.html",
    "css/css-flexbox/parsing/flex-direction-computed.html",
    "css/css-flexbox/parsing/flex-direction-invalid.html",
    "css/css-flexbox/parsing/flex-direction-valid.html",
    "css/css-flexbox/parsing/flex-flow-computed.html",
    "css/css-flexbox/parsing/flex-flow-invalid.html",
    "css/css-flexbox/parsing/flex-flow-shorthand.html",
    "css/css-flexbox/parsing/flex-flow-valid.html",
    "css/css-flexbox/parsing/flex-grow-computed.html",
    "css/css-flexbox/parsing/flex-grow-invalid.html",
    "css/css-flexbox/parsing/flex-grow-valid.html",
    "css/css-flexbox/parsing/flex-invalid.html",
    "css/css-flexbox/parsing/flex-serialization-from-longhands.html",
    "css/css-flexbox/parsing/flex-shorthand.html",
    "css/css-flexbox/parsing/flex-shrink-computed.html",
    "css/css-flexbox/parsing/flex-shrink-invalid.html",
    "css/css-flexbox/parsing/flex-shrink-valid.html",
    "css/css-flexbox/parsing/flex-valid.html",
    "css/css-flexbox/parsing/flex-wrap-computed.html",
    "css/css-flexbox/parsing/flex-wrap-invalid.html",
    "css/css-flexbox/parsing/flex-wrap-valid.html",
    "css/css-flexbox/parsing/order-computed.html",
    "css/css-flexbox/parsing/order-invalid.html",
    "css/css-flexbox/parsing/order-valid.html",
    "css/css-flexbox/parsing/webkit-aliases.html",
    "css/css-values/absolute-length-units-001.html",
    "css/css-values/acos-asin-atan-atan2-serialize.html",
    "css/css-values/calc-angle-values.html",
    "css/css-values/calc-background-position-002.html",
    "css/css-values/calc-catch-divide-by-0.html",
    "css/css-values/calc-dimension-serialization-order.html",
    "css/css-values/calc-in-color-001.html",
    "css/css-values/calc-in-font-feature-settings.html",
    "css/css-values/calc-infinity-nan-serialize-angle.html",
    "css/css-values/calc-infinity-nan-serialize-length.html",
    "css/css-values/calc-infinity-nan-serialize-number.html",
    "css/css-values/calc-infinity-nan-serialize-time.html",
    "css/css-values/calc-integer.html",
    "css/css-values/calc-invalid-parsing.html",
    "css/css-values/calc-letter-spacing.html",
    "css/css-values/calc-linear-radial-conic-gradient-001.html",
    "css/css-values/calc-nesting-002.html",
    "css/css-values/calc-nesting.html",
    "css/css-values/calc-numbers.html",
    "css/css-values/calc-parentheses.html",
    "css/css-values/calc-percentage-position.html",
    "css/css-values/calc-rgb-percent-001.html",
    "css/css-values/calc-rounds-to-integer.html",
    "css/css-values/calc-serialization-002.html",
    "css/css-values/calc-serialization.html",
    "css/css-values/calc-serialize.html",
    "css/css-values/calc-time-values.html",
    "css/css-values/calc-unit-analysis.html",
    "css/css-values/calc-z-index-fractions-001.html",
    "css/css-values/clamp-color-computed.html",
    "css/css-values/clamp-color-invalid.html",
    "css/css-values/clamp-partial-serialize.tentative.html",
    "css/css-values/clamp-length-serialize.html",
    "css/css-values/clamp-none-whitespace.html",
    "css/css-values/exp-log-serialize.html",
    "css/css-values/font-relative-length.html",
    "css/css-values/getComputedStyle-border-radius-001.html",
    "css/css-values/getComputedStyle-border-radius-002.html",
    "css/css-values/getComputedStyle-calc-mixed-units-001.html",
    "css/css-values/getComputedStyle-calc-mixed-units-002.html",
    "css/css-values/getComputedStyle-calc-mixed-units-003.html",
    "css/css-values/hypot-pow-sqrt-serialize.html",
    "css/css-values/lh-rlh-on-root-001.html",
    "css/css-values/lh-unit-003.html",
    "css/css-values/lh-unit-004.html",
    "css/css-values/lh-unit-005.html",
    "css/css-values/minmax-angle-serialize.html",
    "css/css-values/minmax-length-computed.html",
    "css/css-values/minmax-number-serialize.html",
    "css/css-values/minmax-time-serialize.html",
    "css/css-values/percentage-without-context.html",
    "css/css-values/position/position-computed.tentative.html",
    "css/css-values/position/position-invalid.tentative.html",
    "css/css-values/position/position-valid.tentative.html",
    "css/css-values/progress-computed.html",
    "css/css-values/progress-invalid.html",
    "css/css-values/progress-serialize.html",
    "css/css-values/rem-unit-root-element.html",
    "css/css-values/rgba-011.html",
    "css/css-values/rlh-on-root-lengths.html",
    "css/css-values/round-function.html",
    "css/css-values/round-mod-rem-serialize.html",
    "css/css-values/signed-zero.html",
    "css/css-values/signs-abs-serialize.html",
    "css/css-values/sin-cos-tan-serialize.html",
    "css/css-values/tree-counting/calc-sibling-function-parsing.html",
    "css/css-values/tree-counting/calc-sibling-function.html",
    "css/css-values/tree-counting/sibling-function-invalidation.html",
    "css/css-values/tree-counting/sibling-index-linear-gradient-gcs.html",
    "css/css-values/typed-arithmetic-negated-product.html",
    "css/css-values/typed_arithmetic.html",
    "css/css-values/update-subpixel-rem-unit.html",
    "css/css-values/using-font-relative-units-in-font-properties.html",
    "css/css-values/viewport-units-css2-001.html",
    "css/css-values/viewport-units-media-queries.html",
    "css/css-values/viewport-units-modify.html",
    "css/css-values/viewport-units-parsing.html",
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
      computedStyle: PageComputedStyle(), styleDeclarations: PageStyleDeclarations())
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
