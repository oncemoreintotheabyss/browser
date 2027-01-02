import Cookies
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A request's cookies follow its client's site for cookies (RFC 6265bis 5.2): `SameSite`
/// cookies stay off cross-site requests, and off every request from a frame with a cross-site
/// ancestor; `Lax` ones still go with a cross-site top-level navigation that is safe.
@Suite struct SiteForCookiesTests {
  static func store() async throws -> InMemoryCookieStore {
    let store = InMemoryCookieStore()
    let setting = CookieRequest(url: WebURL("https://fixture.test/")!, sameSiteStatus: .sameSite)
    try await store.receive(setCookie: "strict=1; SameSite=Strict; Secure", for: setting)
    try await store.receive(setCookie: "lax=1; SameSite=Lax; Secure", for: setting)
    return store
  }

  static func cookies(_ request: Request) async throws -> String? {
    let network = FixtureNetwork()
    _ = await Fetcher(network: network, cookieStore: try await store()).fetch(request)
    return network.requests.last?.headerList.get("Cookie")
  }

  static func subresource(from page: String, hasCrossSiteAncestor: Bool = false) -> Request {
    var request = Request(url: WebURL("https://fixture.test/script")!)
    request.destination = .script
    request.credentialsMode = .include
    var client = RequestClient(creationURL: WebURL(page)!)
    client.hasCrossSiteAncestor = hasCrossSiteAncestor
    request.client = client
    return request
  }

  @Test func aSameSiteSubresourceGetsEveryCookie() async throws {
    let cookies = try await Self.cookies(Self.subresource(from: "https://www.fixture.test/page"))
    #expect(cookies?.contains("strict=1") == true)
    #expect(cookies?.contains("lax=1") == true)
  }

  @Test func aCrossSiteSubresourceGetsNoSameSiteCookie() async throws {
    #expect(try await Self.cookies(Self.subresource(from: "https://elsewhere.test/page")) == nil)
  }

  @Test func aFrameWithACrossSiteAncestorIsCrossSite() async throws {
    let request = Self.subresource(from: "https://fixture.test/frame", hasCrossSiteAncestor: true)
    #expect(try await Self.cookies(request) == nil)
  }

  @Test func aCrossSiteTopLevelNavigationGetsLaxCookies() async throws {
    var request = Request.navigation(to: WebURL("https://fixture.test/chunked")!)
    request.client = RequestClient(creationURL: WebURL("https://elsewhere.test/page")!)
    #expect(try await Self.cookies(request) == "lax=1")
  }

  @Test func withoutAClientEveryRequestIsSameSite() async throws {
    var request = Request(url: WebURL("https://fixture.test/script")!)
    request.credentialsMode = .include
    #expect(try await Self.cookies(request)?.contains("strict=1") == true)
  }

  /// A page's own request, redirected to `https://fixture.test/script` by `host`.
  static func redirectedSubresource(through host: String) -> Request {
    var request = subresource(from: "https://fixture.test/page")
    request.urlList = [WebURL("https://\(host)/fixture-host-redirect")!]
    request.origin = .origin(WebURL("https://fixture.test/")!.origin)
    return request
  }

  @Test func aRequestRedirectedThroughAnotherSiteIsCrossSite() async throws {
    #expect(try await Self.cookies(Self.redirectedSubresource(through: "elsewhere.test")) == nil)
  }

  @Test func aRequestRedirectedWithinItsSiteIsSameSite() async throws {
    let cookies = try await Self.cookies(Self.redirectedSubresource(through: "www.fixture.test"))
    #expect(cookies?.contains("strict=1") == true)
    #expect(cookies?.contains("lax=1") == true)
  }

  @Test func aTopLevelNavigationRedirectedThroughAnotherSiteGetsLaxCookies() async throws {
    let request = Request.navigation(to: WebURL("https://elsewhere.test/fixture-host-redirect")!)
    #expect(try await Self.cookies(request) == "lax=1")
  }
}
