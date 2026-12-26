import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// A web-platform-tests folder's pages that check their layout with `check-layout-th.js`, run
/// through parsing, Style, and Layout (`CheckLayoutPage`) under ConformanceRunner's ratchet, and
/// reported to the conformance report as one row. A page passes when every one of its checks
/// holds. A page that needs scripting (no checks in its markup, or scripts that do more than
/// check) is skipped as needing scripting.
///
/// The pages expected to fail are listed, one path in the folder per line, in
/// `Tests/ExpectedFailures/wpt/<path>.txt`. A page that fails without being listed fails the
/// test, and so does a listed page that passes. After making more pages pass, run
/// `CONFORMANCE_RATCHET=tighten script/test` to drop them from the list; set
/// `CONFORMANCE_VERBOSE=1` to print each failing page's mismatches. Never add a page to the list
/// by hand.
struct CheckLayoutRatchet: SuiteAdapter {
  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "common",
    "css/CSS2/abspos",
    "css/CSS2/box-display",
    "css/CSS2/floats",
    "css/CSS2/floats-clear",
    "css/CSS2/linebox",
    "css/CSS2/margin-padding-clear",
    "css/CSS2/normal-flow",
    "css/CSS2/positioning",
    "css/CSS2/text",
    "css/css-align",
    "css/css-anchor-position",
    "css/css-box",
    "css/css-break",
    "css/css-content",
    "css/css-display",
    "css/css-exclusions",
    "css/css-flexbox",
    "css/css-gaps",
    "css/css-grid",
    "css/css-inline",
    "css/css-lists",
    "css/css-logical",
    "css/css-multicol",
    "css/css-overflow",
    "css/css-page",
    "css/css-position",
    "css/css-pseudo",
    "css/css-rhythm",
    "css/css-ruby",
    "css/css-shapes",
    "css/css-sizing",
    "css/css-tables",
    "css/css-text/line-breaking",
    "css/css-text/overflow-wrap",
    "css/css-text/white-space",
    "css/css-text/word-break",
    "css/css-viewport",
    "css/css-writing-modes",
    "css/printing",
    "css/support",
    "resources",
  ]

  /// The conformance report's row, for example "wpt css-flexbox".
  let name: String
  /// The folder in the checkout, for example `css/css-flexbox`.
  let path: String
  /// The browser-specs shortname of the spec the row measures, for example `css-flexbox-1`.
  var spec: String?
  /// The root of the web-platform-tests checkout.
  var suiteRoot = PackageFolders(containing: #filePath).suites.appending(path: "wpt")
  /// Whether the folder's other test files are cases of the row too, each skipped as not run
  /// yet (WPTSubtests' `WPTDirectoryCases`: a reftest one case, a testharness.js file its
  /// subtests), so that the row's one record measures the whole folder.
  var countsTheRest = false
  /// Subfolders, by their paths in the folder ending in `/`, whose files another row reports,
  /// left out of the rest.
  var foldersLeftOut: [String] = []

  var folder: URL { suiteRoot.appending(path: path) }

  /// The pages this ratchet runs: the folder's test pages, in its subfolders too, that check
  /// their layout with `check-layout-th.js`, by their paths in the folder. Test pages are found
  /// as web-platform-tests' manifest finds them, so support files and references are left out.
  func pages() throws -> [String] {
    try WPTTestDirectory(path: path, suiteFolder: suiteRoot).testFiles()
      .map { String($0.path.dropFirst(path.count + 1)) }
      .filter { name in
        let text = try? String(contentsOf: folder.appending(path: name), encoding: .utf8)
        return text.map(CheckLayoutPage.usesCheckLayout) ?? false
      }
  }

  /// Every page, by its path in the folder, with its file; then, when the row counts the rest,
  /// the cases of the folder's other test files, with no file, as they are not run.
  func cases() throws -> [TestCase<URL?>] {
    let pages = try pages()
    let pageCases = pages.map { page in
      TestCase(
        id: page,
        input: Optional(folder.appending(path: page)),
        standing: CaseStanding(webPlatformTestPath: "\(path)/\(page)"))
    }
    guard countsTheRest else { return pageCases }
    let directory = WPTTestDirectory(
      path: path, suiteFolder: suiteRoot, fetchedFolders: Self.fetchedFolders)
    let pagesRun = Set(pages)
    let excluded = try directory.testFiles().map(\.path).filter { file in
      let name = String(file.dropFirst(path.count + 1))
      return pagesRun.contains(name) || foldersLeftOut.contains { name.hasPrefix($0) }
    }
    let rest = try WPTDirectoryCases(directory: directory, excluding: Set(excluded)).cases()
    return pageCases + rest.map { TestCase(id: $0.id, input: nil, standing: $0.standing) }
  }

  /// Runs every page, reports the row, and checks the failures against the list.
  func run() async throws {
    let row = ReportRow(name: name, area: .css, suite: "wpt", path: path, spec: spec)
    let ratchet = Ratchet(row: row, folders: PackageFolders(containing: #filePath))
    try await ratchet.run(self) { page in
      guard let file = page.input else {
        return .skip(.other("not run yet: reftests, scripted pages, and crash tests"))
      }
      let outcome = try await CheckLayoutPage(file: file, suiteRoot: suiteRoot).outcome()
      switch outcome {
      case .notRunYet: return .skip(.needsScripting)
      case .checked(let mismatches) where mismatches.isEmpty: return .pass
      case .checked(let mismatches):
        return .fail(expected: "every check holds", actual: mismatches.joined(separator: "; "))
      }
    }
  }
}
