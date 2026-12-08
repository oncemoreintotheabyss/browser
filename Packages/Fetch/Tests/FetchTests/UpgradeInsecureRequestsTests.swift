import Testing
import WebSecurity
import WebURL

@testable import Fetch

/// Main fetch step 5: upgrade-insecure-requests, and its `Upgrade-Insecure-Requests` header.
@Suite struct UpgradeInsecureRequestsTests {
  static let page = WebURL("http://fixture.test/page")!

  static func client(upgrades: Bool) -> RequestClient {
    RequestClient(
      cspList: CSPList(selfOrigin: page.origin),
      insecureRequestsPolicy: InsecureRequestsPolicy(
        upgradesRequests: upgrades,
        upgradeInsecureNavigations: upgrades ? [InsecureRequestsPolicy.HostAndPort(page)] : []
      ),
      mixedContent: MixedContent(clientOrigin: page.origin)
    )
  }

  static func sent(_ request: Request) async -> Request? {
    let network = FixtureNetwork()
    _ = await Fetcher(network: network).fetch(request)
    return network.requests.first
  }

  @Test func upgradesASubresource() async {
    var request = Request(url: WebURL("http://fixture.test/script")!)
    request.destination = .script
    request.client = Self.client(upgrades: true)
    #expect(await Self.sent(request)?.currentURL.scheme == "https")
  }

  @Test func leavesASubresourceWhenThePolicyDoesNotUpgrade() async {
    var request = Request(url: WebURL("http://fixture.test/script")!)
    request.destination = .script
    request.client = Self.client(upgrades: false)
    #expect(await Self.sent(request)?.currentURL.scheme == "http")
  }

  @Test func upgradesATopLevelNavigationOnlyToAnUpgradedHost() async {
    var sameHost = Request.navigation(to: WebURL("http://fixture.test/chunked")!)
    sameHost.client = Self.client(upgrades: true)
    #expect(await Self.sent(sameHost)?.currentURL.scheme == "https")
    var otherHost = Request.navigation(to: WebURL("http://elsewhere.test/chunked")!)
    otherHost.client = Self.client(upgrades: true)
    #expect(await Self.sent(otherHost)?.currentURL.scheme == "http")
  }

  @Test func upgradesANestedNavigationAndAFormSubmission() async {
    var frame = Request.navigation(to: WebURL("http://elsewhere.test/chunked")!)
    frame.destination = .iframe
    frame.client = Self.client(upgrades: true)
    #expect(await Self.sent(frame)?.currentURL.scheme == "https")
    var form = Request.navigation(to: WebURL("http://elsewhere.test/chunked")!)
    form.isFormSubmission = true
    form.client = Self.client(upgrades: true)
    #expect(await Self.sent(form)?.currentURL.scheme == "https")
  }

  @Test func aNavigationSaysItPrefersSecureResponses() async {
    let navigation = Request.navigation(to: WebURL("https://fixture.test/chunked")!)
    #expect(await Self.sent(navigation)?.headerList.get("Upgrade-Insecure-Requests") == "1")
    var subresource = Request(url: WebURL("https://fixture.test/script")!)
    subresource.destination = .script
    #expect(await Self.sent(subresource)?.headerList.contains("Upgrade-Insecure-Requests") == false)
  }
}
