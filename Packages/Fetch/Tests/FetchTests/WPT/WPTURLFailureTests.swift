import Testing
import WPTPageFetching
import WPTSubtests
import WPTTestharness

/// web-platform-tests' `url/failure.html`, run whole through `WPTTestharness` against wptserve,
/// which serves the `urltestdata` files it fetches. Reported here, in the "wpt url" row: its
/// "XHR: <input> should throw" subtests, whose `XMLHttpRequest.open()` parses each input with
/// the page's parser and throws `SyntaxError` (#2040). WebURL ports the constructor-base and
/// `href` subtests and counts the rest of the file, so this counts only its own.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTURLFailureTests {
  static let upstreamFile = "url/failure.html"
  static let prefix = "XHR: "

  @MainActor
  @Test func xmlHttpRequestSubtests() async throws {
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let counted = try WPTSubtestCounter().count(
      WPTTestFile(path: Self.upstreamFile, suiteFolder: suite))
    let upstreamNames = counted.names.filter { $0.hasPrefix(Self.prefix) }
    let page = TestharnessPage(path: Self.upstreamFile, root: suite)
    let results = try await page.runAgainstWPTServer()
    let run = results.caseResults.filter { $0.id.hasPrefix(Self.prefix) }
    // A subtest the page did not register, because its data did not load, fails.
    let outcomes = upstreamNames.indices.map { index in
      let result = run.indices.contains(index) ? run[index] : nil
      let passed = result.map { $0.outcome.isRun && !$0.outcome.isFailure } ?? false
      return (name: Ratchet.escaped(result?.id ?? upstreamNames[index]), passed: passed)
    }
    let ratchet = Ratchet(
      upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: upstreamNames.count)
    try ratchet.check(outcomes)
  }
}
