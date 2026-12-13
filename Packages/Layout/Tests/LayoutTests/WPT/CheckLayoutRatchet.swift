import Foundation
import Testing
import WPTSubtests

/// A web-platform-tests folder's pages that check their layout with `check-layout-th.js`, run
/// through parsing, Style, and Layout (`CheckLayoutPage`) under a ratchet, and reported to the
/// conformance report as one row. A page passes when every one of its checks holds. A page that
/// needs scripting (no checks in its markup, or scripts that do more than check) is not run
/// yet, and is reported as one test not run.
///
/// The pages expected to fail are listed, one file name per line, in
/// `Tests/ExpectedFailures/wpt/<path>.txt`. A page that fails without being listed fails the
/// test, and so does a listed page that passes. After making more pages pass, run
/// `LAYOUT_TIGHTEN_RATCHET=1 script/test` to drop them from the list; set
/// `LAYOUT_WPT_VERBOSE=1` to print each failing page's mismatches. Never add a page to the list
/// by hand.
struct CheckLayoutRatchet {
  /// The conformance report's row, for example "wpt css-flexbox".
  let name: String
  /// The folder in the checkout, for example `css/css-flexbox`.
  let path: String
  /// The root of the web-platform-tests checkout.
  var suiteRoot = Fixtures.packageFolder.appending(path: "Suites/wpt")

  var folder: URL { suiteRoot.appending(path: path) }

  var listFile: URL {
    Fixtures.packageFolder.appending(path: "Tests/ExpectedFailures/wpt/\(path).txt")
  }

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

  /// Runs every page, reports the row, and checks the failures against the list.
  func run() async throws {
    let environment = ProcessInfo.processInfo.environment
    var failures: Set<String> = []
    var total = 0
    for name in try pages() {
      let file = folder.appending(path: name)
      let outcome = try await CheckLayoutPage(file: file, suiteRoot: suiteRoot).outcome()
      guard case .checked(let mismatches) = outcome else {
        try reportNotRunYet(name)
        continue
      }
      total += 1
      guard !mismatches.isEmpty else { continue }
      failures.insert(name)
      if environment["LAYOUT_WPT_VERBOSE"] != nil {
        print("\(name):\n  " + mismatches.joined(separator: "\n  "))
      }
    }
    #expect(total > 0, "no check-layout pages found; run script/bootstrap")
    if environment["LAYOUT_RECORD_RATCHET"] != nil {
      try write(failures)
    }
    try compare(failures, total: total, tightening: environment["LAYOUT_TIGHTEN_RATCHET"] != nil)
  }

  private func compare(_ failures: Set<String>, total: Int, tightening: Bool) throws {
    let listed = Set(
      ((try? String(contentsOf: listFile, encoding: .utf8)) ?? "").split(separator: "\n")
        .map(String.init))
    try ConformanceResult(
      name: name, area: .css, suite: "wpt", path: path,
      passing: total - failures.count, total: total, upstreamTotal: total,
      expectedFailures: listed.count
    ).write()
    let unexpectedFailures = failures.subtracting(listed).sorted()
    #expect(unexpectedFailures == [], "failed without being listed")
    let unexpectedPasses = listed.subtracting(failures).sorted()
    if tightening, !unexpectedPasses.isEmpty {
      try write(listed.intersection(failures))
    } else {
      #expect(unexpectedPasses == [], "listed as failing, and pass or are not run")
    }
  }

  /// A page that needs scripting counts as one test not run yet, as every check-layout page
  /// counts one.
  private func reportNotRunYet(_ page: String) throws {
    try ConformanceResult(
      name: name, area: .css, suite: "wpt", path: "\(path)/\(page)",
      passing: 0, total: 0, upstreamTotal: 1, expectedFailures: 0
    ).write()
  }

  private func write(_ failures: Set<String>) throws {
    try FileManager.default.createDirectory(
      at: listFile.deletingLastPathComponent(), withIntermediateDirectories: true)
    try failures.sorted().map { $0 + "\n" }.joined()
      .write(to: listFile, atomically: true, encoding: .utf8)
  }
}
