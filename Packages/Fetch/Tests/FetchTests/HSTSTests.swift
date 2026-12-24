import Testing
import WebSecurity
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// HSTS in Fetch: HTTP-network fetch stores `Strict-Transport-Security`, main fetch step 10
/// upgrades a Known HSTS Host, and step 5's `Upgrade-Insecure-Requests` header asks whether a
/// host is preloaded.
@Suite struct HSTSTests {
  static func url(_ text: String) -> WebURL { WebURL(text)! }

  @Test func storesTheFirstFieldLineOverHTTPS() async throws {
    let store = InMemoryHSTSStore()
    _ = await Fetcher(network: FixtureNetwork(), hstsStore: store)
      .fetch(.navigation(to: Self.url("https://fixture.test/hsts")))
    let entries = try await store.entries()
    #expect(entries.map(\.host) == ["fixture.test"])
    #expect(entries.first?.includeSubDomains == true)
  }

  @Test func ignoresTheHeaderOverHTTP() async throws {
    let store = InMemoryHSTSStore()
    _ = await Fetcher(network: FixtureNetwork(), hstsStore: store)
      .fetch(.navigation(to: Self.url("http://fixture.test/hsts")))
    #expect(try await store.entries().isEmpty)
  }

  @Test func upgradesAKnownHSTSHostAndItsSubdomains() async throws {
    let store = InMemoryHSTSStore()
    try await store.receive(
      ["max-age=600; includeSubDomains"], for: Self.url("https://fixture.test/"),
      overSecureTransport: true)
    let network = FixtureNetwork()
    let fetcher = Fetcher(network: network, hstsStore: store)
    _ = await fetcher.fetch(.navigation(to: Self.url("http://fixture.test/chunked")))
    _ = await fetcher.fetch(.navigation(to: Self.url("http://www.fixture.test/chunked")))
    _ = await fetcher.fetch(.navigation(to: Self.url("http://elsewhere.test/chunked")))
    #expect(network.requests.map(\.currentURL.scheme) == ["https", "https", "http"])
  }

  @Test func upgradesARedirectToAKnownHSTSHost() async throws {
    let store = InMemoryHSTSStore()
    try await store.receive(
      ["max-age=600"], for: Self.url("https://fixture.test/"), overSecureTransport: true)
    let network = FixtureNetwork()
    _ = await Fetcher(network: network, hstsStore: store)
      .fetch(.navigation(to: Self.url("https://fixture.test/insecure-redirect")))
    #expect(network.requests.map(\.currentURL.serialized).last == "https://fixture.test/script")
  }

  @Test func aPreloadedHostGetsNoUpgradeInsecureRequestsHeader() async {
    let preloadList = InMemoryHSTSPreloadList([
      HSTSPreloadEntry(host: "fixture.test", includeSubDomains: false)
    ])
    let network = FixtureNetwork()
    let fetcher = Fetcher(network: network, hstsStore: InMemoryHSTSStore(preloadList: preloadList))
    _ = await fetcher.fetch(.navigation(to: Self.url("https://fixture.test/chunked")))
    _ = await fetcher.fetch(.navigation(to: Self.url("https://elsewhere.test/chunked")))
    let headers = network.requests.map { $0.headerList.get("Upgrade-Insecure-Requests") }
    #expect(headers == [nil, "1"])
  }
}
