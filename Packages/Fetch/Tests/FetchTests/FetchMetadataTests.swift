import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// "Append the Fetch metadata headers for a request"
/// (https://w3c.github.io/webappsec-fetch-metadata/#abstract-opdef-append-the-fetch-metadata-headers-for-a-request).
@Suite struct FetchMetadataTests {
  static let page = WebURL("https://page.test/index.html")!

  static func sent(_ url: String, configure: (inout Request) -> Void = { _ in }) async
    -> HeaderList?
  {
    let network = FixtureNetwork()
    var request = Request(url: WebURL(url)!)
    request.origin = .origin(page.origin)
    request.mode = .noCORS
    configure(&request)
    _ = await Fetcher(network: network).fetch(request)
    return network.requests.first?.headerList
  }

  @Test func aSubresourceGetsItsDestinationModeAndSite() async {
    let headers = await Self.sent("https://page.test/script") { $0.destination = .script }
    #expect(headers?.get("Sec-Fetch-Dest") == "script")
    #expect(headers?.get("Sec-Fetch-Mode") == "no-cors")
    #expect(headers?.get("Sec-Fetch-Site") == "same-origin")
    #expect(headers?.contains("Sec-Fetch-User") == false)
  }

  @Test func anEmptyDestinationIsEmpty() async {
    #expect(await Self.sent("https://page.test/script")?.get("Sec-Fetch-Dest") == "empty")
  }

  @Test func theSiteComparesEveryURLInTheList() async {
    #expect(await Self.sent("https://www.page.test/script")?.get("Sec-Fetch-Site") == "same-site")
    #expect(await Self.sent("https://other.test/script")?.get("Sec-Fetch-Site") == "cross-site")
    #expect(await Self.sent("https://page.test:8443/script")?.get("Sec-Fetch-Site") == "same-site")
    let back = await Self.sent("https://page.test/script") {
      $0.urlList = [WebURL("https://other.test/redirect")!, WebURL("https://page.test/script")!]
    }
    #expect(back?.get("Sec-Fetch-Site") == "cross-site")
  }

  @Test func aSchemeChangeIsCrossSite() async {
    let headers = await Self.sent("https://page.test/script") {
      $0.origin = .origin(WebURL("http://page.test/")!.origin)
    }
    #expect(headers?.get("Sec-Fetch-Site") == "cross-site")
  }

  @Test func anInsecureURLGetsNone() async {
    let headers = await Self.sent("http://page.test/script")
    #expect(headers?.contains("Sec-Fetch-Dest") == false)
    #expect(headers?.contains("Sec-Fetch-Site") == false)
  }

  @Test func anAddressBarNavigationIsNoneAndUserActivated() async {
    let network = FixtureNetwork()
    _ = await Fetcher(network: network).fetch(.navigation(to: WebURL("https://page.test/script")!))
    let headers = network.requests.first?.headerList
    #expect(headers?.get("Sec-Fetch-Site") == "none")
    #expect(headers?.get("Sec-Fetch-Mode") == "navigate")
    #expect(headers?.get("Sec-Fetch-Dest") == "document")
    #expect(headers?.get("Sec-Fetch-User") == "?1")
  }

  @Test func aNavigationWithoutUserActivationHasNoUserHeader() async {
    let headers = await Self.sent("https://page.test/script") {
      $0.mode = .navigate
      $0.destination = .iframe
    }
    #expect(headers?.get("Sec-Fetch-Site") == "same-origin")
    #expect(headers?.contains("Sec-Fetch-User") == false)
  }
}
