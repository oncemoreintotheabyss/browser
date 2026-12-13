import Foundation
import Testing

/// web-platform-tests `css/css-flexbox`: every page there that checks its
/// layout with `check-layout-th.js`, run through parsing, Style, and
/// Layout (`CheckLayoutPage`), under a ratchet. A page passes when every
/// one of its checks holds. A page that needs scripting (no checks in its
/// markup, or scripts that do more than check) is not run yet, and is
/// reported as one test not run.
///
/// The pages expected to fail are listed, one file name per line, in
/// `Tests/ExpectedFailures/wpt/css/css-flexbox.txt`. A page that fails
/// without being listed fails the test, and so does a listed page that
/// passes. After making more pages pass, run
/// `LAYOUT_TIGHTEN_RATCHET=1 script/test` to drop them from the list; set
/// `LAYOUT_WPT_VERBOSE=1` to print each failing page's mismatches. Never
/// add a page to the list by hand.
struct FlexboxConformanceTests {
  static let path = "css/css-flexbox"
  static let suiteRoot = Fixtures.packageFolder.appending(path: "Suites/wpt")
  static let listFile = Fixtures.packageFolder.appending(
    path: "Tests/ExpectedFailures/wpt/\(path).txt")

  static let folder = suiteRoot.appending(path: path)

  /// The file names of the pages at the top of the folder that check their layout with
  /// `check-layout-th.js`: the pages this test runs.
  static func checkLayoutPages() throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: folder.path())
      .filter { $0.hasSuffix(".html") }.sorted()
      .filter { name in
        let text = try? String(contentsOf: folder.appending(path: name), encoding: .utf8)
        return text.map(CheckLayoutPage.usesCheckLayout) ?? false
      }
  }

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    let environment = ProcessInfo.processInfo.environment
    var failures: Set<String> = []
    var total = 0
    for name in try Self.checkLayoutPages() {
      let file = Self.folder.appending(path: name)
      let outcome = try await CheckLayoutPage(file: file, suiteRoot: Self.suiteRoot).outcome()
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
    let listed = Set(
      ((try? String(contentsOf: Self.listFile, encoding: .utf8)) ?? "").split(separator: "\n")
        .map(String.init))
    try ConformanceResult(
      name: "wpt css-flexbox", area: .css, suite: "wpt", path: Self.path,
      passing: total - failures.count, total: total, upstreamTotal: total,
      expectedFailures: listed.count
    ).write()
    let unexpectedFailures = failures.subtracting(listed).sorted()
    #expect(unexpectedFailures == [], "failed without being listed")
    let unexpectedPasses = listed.subtracting(failures).sorted()
    if environment["LAYOUT_TIGHTEN_RATCHET"] != nil, !unexpectedPasses.isEmpty {
      try write(listed.intersection(failures))
    } else {
      #expect(unexpectedPasses == [], "listed as failing, and pass or are not run")
    }
  }

  /// A page that needs scripting counts as one test not run yet, as every check-layout page
  /// counts one.
  private func reportNotRunYet(_ name: String) throws {
    try ConformanceResult(
      name: "wpt css-flexbox", area: .css, suite: "wpt", path: "\(Self.path)/\(name)",
      passing: 0, total: 0, upstreamTotal: 1, expectedFailures: 0
    ).write()
  }

  private func write(_ failures: Set<String>) throws {
    try FileManager.default.createDirectory(
      at: Self.listFile.deletingLastPathComponent(), withIntermediateDirectories: true)
    try failures.sorted().map { $0 + "\n" }.joined()
      .write(to: Self.listFile, atomically: true, encoding: .utf8)
  }
}
