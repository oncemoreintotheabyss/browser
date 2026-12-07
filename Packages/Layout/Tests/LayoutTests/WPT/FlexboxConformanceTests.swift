import Foundation
import Testing

/// web-platform-tests `css/css-flexbox`: every page there that checks its
/// layout with `check-layout-th.js`, run through parsing, Style, and
/// Layout (`CheckLayoutPage`), under a ratchet. A page passes when every
/// one of its checks holds.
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

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    let environment = ProcessInfo.processInfo.environment
    let folder = Self.suiteRoot.appending(path: Self.path)
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path())
      .filter { $0.hasSuffix(".html") }.sorted()
    var failures: Set<String> = []
    var total = 0
    for name in names {
      let file = folder.appending(path: name)
      guard let text = try? String(contentsOf: file, encoding: .utf8),
        CheckLayoutPage.usesCheckLayout(text)
      else { continue }
      total += 1
      let mismatches = try await CheckLayoutPage(file: file, suiteRoot: Self.suiteRoot).mismatches()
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
      passing: total - failures.count, total: total, expectedFailures: listed.count
    ).write()
    let unexpectedFailures = failures.subtracting(listed).sorted()
    #expect(unexpectedFailures == [], "failed without being listed")
    let unexpectedPasses = listed.subtracting(failures).sorted()
    if environment["LAYOUT_TIGHTEN_RATCHET"] != nil, !unexpectedPasses.isEmpty {
      try write(listed.intersection(failures))
    } else {
      #expect(unexpectedPasses == [], "listed as failing, and pass")
    }
  }

  private func write(_ failures: Set<String>) throws {
    try FileManager.default.createDirectory(
      at: Self.listFile.deletingLastPathComponent(), withIntermediateDirectories: true)
    try failures.sorted().map { $0 + "\n" }.joined()
      .write(to: Self.listFile, atomically: true, encoding: .utf8)
  }
}
