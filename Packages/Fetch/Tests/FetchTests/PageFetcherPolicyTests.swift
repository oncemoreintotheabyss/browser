import PageFetching
import ScriptEngineInterface
import Testing
import WebSecurity
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A page's fetches are checked against the Content Security Policies of the document that
/// makes each, at each redirect too, and their violations are reported at it (#3906).
@MainActor
@Suite struct PageFetcherPolicyTests {
  private let network = FixtureNetwork()

  /// The violations reported at the document.
  @MainActor private final class Violations {
    var reported: [SecurityPolicyViolation] = []
  }

  private let violations = Violations()

  /// A page whose document at `document`, or the page's own for nil, has `policy`.
  private func fetcher(policy: String, of document: String? = nil) -> PageFetcher {
    let page = WebURL("https://fixture.test/page")!
    let list = CSPList(
      contentSecurityPolicy: [policy], contentSecurityPolicyReportOnly: [], responseURL: page)
    return PageFetcher(
      fetcher: Fetcher(network: network), client: RequestClient(creationURL: page),
      policies: { [violations] request in
        guard request.client?.url == document else { return nil }
        return DocumentRequestPolicies(cspList: list) { violations.reported.append($0) }
      })
  }

  private func response(
    _ request: ResourceRequest, from fetcher: PageFetcher
  ) async -> ResourceResponse? {
    await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
  }

  private static let redirected = "https://fixture.test/other-host-redirect"

  @Test func aRedirectThePolicyForbidsIsBlockedAndReported() async {
    let fetcher = fetcher(policy: "connect-src 'self'")
    let response = await response(ResourceRequest(url: Self.redirected), from: fetcher)

    #expect(response == nil)
    #expect(network.requests.count == 1)
    // The report names the URL the page asked for, not where the redirect went.
    #expect(violations.reported.map(\.effectiveDirective) == ["connect-src"])
    #expect(violations.reported.map(\.blockedURI) == [Self.redirected])
  }

  @Test func aBlockedCrossOriginFrameIsNamedByItsOrigin() async {
    let page = "https://fixture.test/page"
    let fetcher = fetcher(policy: "frame-src 'self'", of: page)
    let frame = ResourceRequest(
      url: "https://elsewhere.test/frame?secret", mode: "navigate", destination: "iframe",
      client: ResourceClient(url: page))

    #expect(await response(frame, from: fetcher) == nil)
    #expect(violations.reported.map(\.blockedURI) == ["https://elsewhere.test"])
  }

  @Test func anotherDocumentsPolicyDoesNotApply() async {
    let fetcher = fetcher(policy: "connect-src 'none'", of: "https://fixture.test/frame")
    let url = "https://fixture.test/top.txt"
    let fromThePage = await response(ResourceRequest(url: url), from: fetcher)
    let fromTheFrame = await response(
      ResourceRequest(url: url, client: ResourceClient(url: "https://fixture.test/frame")),
      from: fetcher)

    #expect(fromThePage?.status == 200)
    #expect(fromTheFrame == nil)
    #expect(violations.reported.count == 1)
  }

  /// The main thread is blocked while the request is out, so its violations are reported once
  /// it is answered.
  @Test(.timeLimit(.minutes(1)))
  func aSynchronousRequestsViolationsAreReportedAfterIt() async {
    let fetcher = fetcher(policy: "connect-src 'self'")
    let response = fetcher.fetchSynchronously(ResourceRequest(url: Self.redirected))

    #expect(response == nil)
    #expect(network.requests.count == 1)
    #expect(violations.reported.map(\.blockedURI) == [Self.redirected])
  }
}
