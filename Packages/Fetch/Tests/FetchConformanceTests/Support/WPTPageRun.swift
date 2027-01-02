import ConformanceRunner
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTPageFetching
import WPTSubtests
import WPTTestharness

@testable import FetchTestSupport

/// One web-platform-tests file run whole through `WPTTestharness` against wptserve, and checked
/// against its expected-failure list: in JavaScriptCore with this package's header rules
/// (`PageHeaderRules`), `WebURL`'s parser (`PageURLs`), `FormEncoding`'s encodings
/// (`PageForms`), `MIMESniffing`'s parser (`PageMIMETypes`), `TextEncoding`'s encodings
/// (`PageEncodings`), and `Infra`'s forgiving-base64 (`PageBase64`), the page's `fetch()` and
/// `XMLHttpRequest` going to wptserve through this package's `Fetcher` (`WPTPageFetcher`).
/// A subtest `WPTSubtestCounter` counts beyond those the page registered fails, so a file's
/// total does not shrink.
@MainActor
struct WPTPageRun {
  let path: String

  /// Whether the page's own document comes from wptserve too, for a page that tests its own
  /// response.
  var fetchesDocument = false

  /// Whether the page's Content Security Policies, and its frames', are enforced
  /// (`FetchedPagePolicies`), for a page that tests them.
  var enforcesPolicies = false

  /// Where wptserve serves the file, as its name asks: over HTTP/2 for an `.h2.` file, over
  /// HTTPS for an `.https.` one, and over HTTP otherwise.
  var origin: String {
    let name = path.split(separator: "/").last ?? ""
    if name.contains(".h2.") { return "https://web-platform.test:9000" }
    if name.contains(".https.") { return TestharnessPage.secureOrigin }
    return TestharnessPage.origin
  }

  /// Runs the page and checks it, running it once more when a subtest fails unexpectedly, as a
  /// page can under load (#2014). The second run has wptserve to itself (#3054).
  func check() async throws {
    let expectedFailures = Fixtures.package.appending(
      path: "Tests/ExpectedFailures/wpt/\(path).txt")
    let listed = (try? String(contentsOf: expectedFailures, encoding: .utf8)) ?? ""
    let listsHarness = listed.split(separator: "\n").contains { $0 == Self.harnessCase }
    let first = try await Self.harnessSettled(
      try await outcomes(), listsHarness: listsHarness, rerun: rerunOutcomes)
    try await Ratchet(upstreamPath: "wpt/" + path).check(first, retryingWith: rerunOutcomes)
  }

  /// The outcomes of the page run again, alone.
  private func rerunOutcomes() async throws -> [(name: String, passed: Bool)] {
    try await outcomes(alone: true)
  }

  private static let harnessCase = Ratchet.escaped(TestharnessResults.harnessCaseID)

  /// The outcomes of a page whose harness failed without being listed, run once more: when
  /// its harness then completes, the second run is taken whole, since a harness that completes
  /// leaves no case of its own; otherwise the first run stands (#2803, #2832).
  static func harnessSettled(
    _ first: [(name: String, passed: Bool)], listsHarness: Bool,
    rerun: () async throws -> [(name: String, passed: Bool)]
  ) async throws -> [(name: String, passed: Bool)] {
    let failed = { (run: [(name: String, passed: Bool)]) in
      run.contains { $0.name == harnessCase && !$0.passed }
    }
    guard failed(first), !listsHarness else { return first }
    let again = try await rerun()
    return failed(again) ? first : again
  }

  private func outcomes(alone: Bool = false) async throws -> [(name: String, passed: Bool)] {
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let page = TestharnessPage(path: path, root: suite, origin: origin)
    let results = try await page.runAgainstWPTServer(
      alone: alone, fetchesDocument: fetchesDocument,
      policies: enforcesPolicies ? FetchedPagePolicies(page: page) : nil)
    let counted = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suite))
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .error("not registered"))
    }
    return (run + notRegistered).map {
      (name: Ratchet.escaped($0.id), passed: !$0.outcome.isFailure)
    }
  }
}
