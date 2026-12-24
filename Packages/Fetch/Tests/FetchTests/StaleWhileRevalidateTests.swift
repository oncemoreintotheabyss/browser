import Testing
import WebSecurity
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A stale-while-revalidate response is served at once to a request with a client, and
/// validated in the background; a request without a client waits for the validation.
@Suite(.timeLimit(.minutes(1))) struct StaleWhileRevalidateTests {
  static func cache() -> FakeCachePartition {
    let cache = FakeCachePartition()
    cache.preload(
      HTTPCacheStepsTests.storedResponse(), at: HTTPCacheStepsTests.url, needsValidation: true,
      isStaleWhileRevalidate: true)
    return cache
  }

  static func request(withClient: Bool) -> Request {
    var request = Request.navigation(to: FetcherTests.web("chunked"))
    if withClient {
      request.client = RequestClient(creationURL: WebURL("https://fixture.test/page")!)
    }
    return request
  }

  @Test func aClientGetsTheStaleResponseAtOnceAndItIsRevalidatedAfter() async throws {
    let cache = Self.cache()
    let network = FixtureNetwork()
    let response = await Fetcher(network: network, httpCache: cache).fetch(
      Self.request(withClient: true))
    #expect(String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self) == "stored")
    for _ in 0..<10_000 where !cache.calls.contains("store") { await Task.yield() }
    #expect(network.requests.first?.headerList.get("If-None-Match") == "\"v1\"")
    #expect(cache.calls.contains("store"))
  }

  @Test func withoutAClientItIsValidatedFirst() async throws {
    let cache = Self.cache()
    let network = FixtureNetwork()
    let response = await Fetcher(network: network, httpCache: cache).fetch(
      Self.request(withClient: false))
    #expect(String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self) != "stored")
    #expect(network.requests.count == 1)
  }
}
