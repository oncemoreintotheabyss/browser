import ConformanceRunner
import Foundation

/// Where the conformance ratchets, on ConformanceRunner, find their suites
/// and lists: a list of the cases expected to fail per upstream file,
/// `Tests/ExpectedFailures/<suite>/<path of the upstream file>.txt`, one
/// case name per line. A file with no list has no expected failures. After
/// making more cases pass, run `CONFORMANCE_RATCHET=tighten script/test` to
/// drop them from the lists. Never add a case to a list by hand.
enum ConformanceRatchet {
  static let folders = PackageFolders(containing: #filePath)

  /// The pinned web-platform-tests checkout that `script/bootstrap` fetches.
  static let suite = folders.suites.appending(path: "wpt")

  /// The folders of web-platform-tests `script/bootstrap` fetches, the only ones `WPTSubtests`
  /// reads scripts from, so the counts do not depend on what other packages fetch into the
  /// shared cache. Keep it the same as the bootstrap's list.
  static let fetchedFolders = [
    "common",
    "css/css-align/parsing",
    "css/css-backgrounds/parsing",
    "css/css-borders/parsing",
    "css/css-box/parsing",
    "css/css-cascade",
    "css/css-color",
    "css/css-color-adjust",
    "css/css-color-hdr",
    "css/css-conditional",
    "css/css-contain",
    "css/css-content/parsing",
    "css/css-display/parsing",
    "css/css-env",
    "css/css-flexbox/parsing",
    "css/css-fonts/parsing",
    "css/css-forced-color-adjust",
    "css/css-grid/parsing",
    "css/css-images/parsing",
    "css/css-inline/parsing",
    "css/css-lists/parsing",
    "css/css-logical/parsing",
    "css/css-mixins",
    "css/css-namespaces",
    "css/css-nesting",
    "css/css-overflow/parsing",
    "css/css-page/parsing",
    "css/css-position/parsing",
    "css/css-properties-values-api",
    "css/css-size-adjust/parsing",
    "css/css-sizing/parsing",
    "css/css-sizing/stretch",
    "css/css-style-attr",
    "css/css-tables/parsing",
    "css/css-text/parsing",
    "css/css-text-decor/parsing",
    "css/css-ui/parsing",
    "css/css-values",
    "css/css-variables",
    "css/css-viewport/zoom/parsing",
    "css/css-will-change/parsing",
    "css/css-writing-modes/parsing",
    "css/filter-effects/parsing",
    "css/mediaqueries",
    "css/selectors",
    "css/support",
    "html/resources",
    "interfaces",
    "resources",
  ]

  /// The cases in order, a repeated name numbered as `WPTSubtestCases`
  /// numbers a repeated subtest: `name`, then `name (2)`. A file can check
  /// the same value twice.
  static func numbered(_ cases: [(name: String, failed: Bool)]) -> [(name: String, failed: Bool)] {
    var seen: [String: Int] = [:]
    return cases.map { name, failed in
      seen[name, default: 0] += 1
      let count = seen[name, default: 1]
      return (name: count == 1 ? name : "\(name) (\(count))", failed: failed)
    }
  }

  /// A case by its name: a pass, or a failure.
  static func result(name: String, failed: Bool) -> CaseResult {
    CaseResult(
      id: name,
      outcome: failed ? .fail(expected: "what upstream asserts", actual: "something else") : .pass)
  }
}
