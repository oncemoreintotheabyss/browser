import Cookies
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

@Suite struct CookieTests {
  static func web(_ name: String) -> WebURL { WebURL("https://fixture.test/\(name)")! }

  static func cookieRequest(_ url: WebURL) -> CookieRequest {
    CookieRequest(url: url, sameSiteStatus: .sameSite)
  }

  @Test func storesEachSetCookieValueSeparately() async throws {
    let store = InMemoryCookieStore()
    let fetcher = Fetcher(network: FixtureNetwork(), cookieStore: store)
    _ = await fetcher.fetch(.navigation(to: Self.web("cookies")))
    let names = try await store.cookies().map(\.name).sorted()
    #expect(names == ["a", "b"])
    let value = try await store.cookieString(for: Self.cookieRequest(Self.web("x")))
    #expect(value.contains("b=2, c=3"))
  }

  @Test func sendsStoredCookies() async throws {
    let store = InMemoryCookieStore()
    try await store.receive(setCookie: "a=1", for: Self.cookieRequest(Self.web("")))
    let network = FixtureNetwork()
    let fetcher = Fetcher(network: network, cookieStore: store)
    _ = await fetcher.fetch(.navigation(to: Self.web("chunked")))
    #expect(network.requests.first?.headerList.get("Cookie") == "a=1")
  }

  @Test func storesEachRedirectHopsCookiesBeforeFollowingIt() async throws {
    let store = InMemoryCookieStore()
    let network = FixtureNetwork()
    let fetcher = Fetcher(network: network, cookieStore: store)
    let response = await fetcher.fetch(.navigation(to: Self.web("cookies-redirect")))
    #expect(response.status == 200)
    #expect(network.requests.first?.headerList.contains("Cookie") == false)
    #expect(network.requests.last?.headerList.get("Cookie") == "hop=1")
  }

  @Test func omitsCookiesWhenCredentialsAreNotIncluded() async throws {
    let store = InMemoryCookieStore()
    try await store.receive(setCookie: "a=1", for: Self.cookieRequest(Self.web("")))
    let network = FixtureNetwork()
    let fetcher = Fetcher(network: network, cookieStore: store)
    var request = Request.navigation(to: Self.web("cookies"))
    request.credentialsMode = .omit
    _ = await fetcher.fetch(request)
    #expect(network.requests.first?.headerList.contains("Cookie") == false)
    #expect(try await store.cookies().map(\.name) == ["a"])
  }

  @Test func withoutAStoreThereAreNoCookies() async throws {
    let network = FixtureNetwork()
    _ = await Fetcher(network: network).fetch(.navigation(to: Self.web("cookies-redirect")))
    #expect(network.requests.allSatisfy { !$0.headerList.contains("Cookie") })
  }
}
