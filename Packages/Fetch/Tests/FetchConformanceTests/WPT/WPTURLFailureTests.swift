import Testing
import WPTPageFetching
import WPTSubtests
import WPTTestharness

@testable import FetchTestSupport

/// web-platform-tests' `url/failure.html`, run whole through `WPTTestharness` against wptserve,
/// which serves the `urltestdata` files it fetches. Reported here, in the "wpt url" row: its
/// subtests that hand each input to a window's API, which parses it with the page's parser and
/// throws: "XHR: <input> should throw" (`XMLHttpRequest.open()`, #2040), "sendBeacon(): …"
/// (`navigator.sendBeacon()`), "window.open(): …" (#2121), and "Location's href: …" (a frame
/// window's `location`, #2360). WebURL ports the constructor-base and `href` subtests, so this
/// counts only its own.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTURLFailureTests {
  static let upstreamFile = "url/failure.html"
  static let prefixes = ["Location's href: ", "XHR: ", "sendBeacon(): ", "window.open(): "]

  static func isReportedHere(_ name: String) -> Bool {
    prefixes.contains { name.hasPrefix($0) }
  }

  @MainActor
  @Test func windowAPISubtests() async throws {
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let counted = try WPTSubtestCounter().count(
      WPTTestFile(path: Self.upstreamFile, suiteFolder: suite))
    let upstreamNames = counted.names.filter(Self.isReportedHere)
    let page = TestharnessPage(path: Self.upstreamFile, root: suite)
    let results = try await page.runAgainstWPTServer()
    let run = results.caseResults.filter { Self.isReportedHere($0.id) }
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
