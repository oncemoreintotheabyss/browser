import ConformanceRunner
import JavaScriptCoreEngine
import Testing
import WPTPageFetching
import WPTSubtests
import WPTTestharness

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

  /// Where wptserve serves the file, as its name asks: over HTTP/2 for an `.h2.` file, over
  /// HTTPS for an `.https.` one, and over HTTP otherwise.
  var origin: String {
    let name = path.split(separator: "/").last ?? ""
    if name.contains(".h2.") { return "https://web-platform.test:9000" }
    if name.contains(".https.") { return TestharnessPage.secureOrigin }
    return TestharnessPage.origin
  }

  /// Runs the page and checks it, running it once more when a subtest fails unexpectedly, as a
  /// page can under load (#2014).
  func check() async throws {
    try await Ratchet(upstreamPath: "wpt/" + path).check(
      try await outcomes(), retryingWith: { Self.withHarnessCase(try await outcomes()) })
  }

  /// A run's outcomes with the harness case passing when the harness completed: the case is
  /// there only when the harness fails, so without it a first run's harness failure could not
  /// pass when the page is run again (#2803).
  static func withHarnessCase(_ outcomes: [(name: String, passed: Bool)]) -> [(
    name: String, passed: Bool
  )] {
    let harness = Ratchet.escaped(TestharnessResults.harnessCaseID)
    if outcomes.contains(where: { $0.name == harness }) { return outcomes }
    return outcomes + [(name: harness, passed: true)]
  }

  private func outcomes() async throws -> [(name: String, passed: Bool)] {
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let page = TestharnessPage(path: path, root: suite, origin: origin)
    let results = try await page.runAgainstWPTServer()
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
