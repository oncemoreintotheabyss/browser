import Testing
import WebSecurity
import WebURL

@testable import Fetch

/// Main fetch's mixed content steps: 6 (upgrade), 7 (block the request), and 20 (block the
/// response), for a client that is a secure page.
@Suite struct MixedContentTests {
  static let page = WebURL("https://page.test/")!

  static func request(_ url: String, destination: Destination) -> Request {
    var request = Request(url: WebURL(url)!)
    request.destination = destination
    request.client = RequestClient(
      cspList: CSPList(selfOrigin: page.origin),
      mixedContent: MixedContent(clientOrigin: page.origin)
    )
    return request
  }

  @Test func blocksAnInsecureScriptRequest() async {
    let network = FixtureNetwork()
    let request = Self.request("http://fixture.test/script", destination: .script)
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.networkError?.kind == .blocked)
    #expect(network.requests.isEmpty)
  }

  @Test func upgradesAnInsecureImageRequest() async {
    let network = FixtureNetwork()
    let request = Self.request("http://fixture.test/chunked", destination: .image)
    let response = await Fetcher(network: network).fetch(request)
    #expect(!response.isNetworkError)
    #expect(network.requests.first?.currentURL.scheme == "https")
  }

  @Test func blocksARedirectToAnInsecureScript() async {
    let network = FixtureNetwork()
    let request = Self.request("https://fixture.test/insecure-redirect", destination: .script)
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.networkError?.kind == .blocked)
    #expect(network.requests.count == 1)
  }

  @Test func allowsAnInsecureTopLevelNavigation() async {
    var request = Request.navigation(to: WebURL("http://fixture.test/chunked")!)
    request.client = Self.request("http://fixture.test/", destination: .document).client
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)
    #expect(response.status == 200)
  }

  @Test func withoutAClientNothingIsBlocked() async {
    var request = Request(url: WebURL("http://fixture.test/script")!)
    request.destination = .script
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)
    #expect(!response.isNetworkError)
  }
}
