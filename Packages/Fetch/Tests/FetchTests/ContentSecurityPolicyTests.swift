import Testing
import WebSecurity
import WebURL

@testable import Fetch

/// Main fetch's Content Security Policy steps: 4 (report-only violations), 7 (block the
/// request, on every redirect), and 20 (block the response).
@Suite struct ContentSecurityPolicyTests {
  static let page = WebURL("https://fixture.test/page")!

  actor Reporter: CSPViolationReporter {
    var violations: [CSPViolation] = []

    func report(_ violation: CSPViolation) {
      violations.append(violation)
    }
  }

  static func request(
    _ url: String,
    policy: String,
    reportOnly: String = "",
    reporter: Reporter? = nil
  ) -> Request {
    var request = Request(url: WebURL(url)!)
    request.destination = .script
    let cspList = CSPList(
      contentSecurityPolicy: policy.isEmpty ? [] : [policy],
      contentSecurityPolicyReportOnly: reportOnly.isEmpty ? [] : [reportOnly],
      responseURL: page
    )
    request.client = RequestClient(
      cspList: cspList,
      mixedContent: MixedContent(clientOrigin: page.origin),
      violationReporter: reporter
    )
    return request
  }

  @Test func blocksAndReportsARequestThePolicyForbids() async {
    let network = FixtureNetwork()
    let reporter = Reporter()
    let request = Self.request(
      "https://fixture.test/script", policy: "script-src 'none'", reporter: reporter)
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.networkError?.kind == .blocked)
    #expect(network.requests.isEmpty)
    #expect(await reporter.violations.map(\.effectiveDirective) == ["script-src-elem"])
  }

  @Test func reportOnlyReportsWithoutBlocking() async {
    let reporter = Reporter()
    let request = Self.request(
      "https://fixture.test/script", policy: "", reportOnly: "script-src 'none'",
      reporter: reporter)
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)
    #expect(!response.isNetworkError)
    // Reported twice, as the standard says: before the request (step 4) and on its response.
    #expect(await reporter.violations.map(\.disposition) == [.report, .report])
  }

  @Test func allowsAScriptWithTheNonce() async {
    var request = Self.request("https://fixture.test/script", policy: "script-src 'nonce-abc'")
    request.cryptographicNonceMetadata = "abc"
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)
    #expect(!response.isNetworkError)
  }

  @Test func blocksARedirectToAnotherHost() async {
    let network = FixtureNetwork()
    let request = Self.request(
      "https://fixture.test/other-host-redirect", policy: "script-src https://fixture.test")
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.networkError?.kind == .blocked)
    #expect(network.requests.count == 1)
  }
}
