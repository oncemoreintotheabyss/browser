import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// HTTP-network-or-cache fetch's use of an HTTP cache partition, per cache mode, against a
/// fake partition.
@Suite struct HTTPCacheStepsTests {
  static let url = "https://fixture.test/chunked"

  static func storedResponse() -> Response {
    var headerList = HeaderList()
    headerList.append(name: "ETag", value: "\"v1\"")
    headerList.append(name: "Last-Modified", value: "Tue, 01 Dec 2026 00:00:00 GMT")
    return Response(headerList: headerList, body: .bytes(Array("stored".utf8)))
  }

  struct Result {
    var body: String
    /// The requests the network saw.
    var network: [Request]
    var response: Response
  }

  /// Fetches `name` with `mode`.
  static func fetch(
    _ name: String = "chunked",
    mode: CacheMode = .default,
    method: Method = .get,
    cache: FakeCachePartition
  ) async throws -> Result {
    let network = FixtureNetwork()
    var request = Request.navigation(to: FetcherTests.web(name))
    request.cacheMode = mode
    request.method = method
    let response = await Fetcher(network: network, httpCache: cache).fetch(request)
    let body = String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
    return Result(body: body, network: network.requests, response: response)
  }

  @Test func aFreshStoredResponseIsUsedWithoutTheNetwork() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.storedResponse(), at: Self.url)
    let result = try await Self.fetch(cache: cache)
    #expect(result.body == "stored")
    #expect(result.network.isEmpty)
  }

  @Test func aStoredResponseThatNeedsValidationIsValidated() async throws {
    let cache = FakeCachePartition()
    let url = "https://fixture.test/not-modified"
    cache.preload(Self.storedResponse(), at: url, needsValidation: true)
    let result = try await Self.fetch("not-modified", cache: cache)
    #expect(result.network.count == 1)
    #expect(result.network.first?.headerList.get("If-None-Match") == "\"v1\"")
    #expect(result.network.first?.headerList.get("If-Modified-Since") != nil)
    #expect(result.body == "stored")
    #expect(result.response.status == 200)
    #expect(result.response.headerList.get("X-Freshened") == "yes")
    #expect(cache.calls == ["lookup", "freshen"])
  }

  @Test func aMissGoesToTheNetworkAndIsStored() async throws {
    let cache = FakeCachePartition()
    let first = try await Self.fetch(cache: cache)
    #expect(first.body == "Hello, world")
    let second = try await Self.fetch(cache: cache)
    #expect(second.body == "Hello, world")
    #expect(second.network.isEmpty)
    #expect(cache.calls == ["lookup", "store", "lookup"])
  }

  @Test func noStoreActsAsIfThereWereNoCache() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.storedResponse(), at: Self.url)
    let result = try await Self.fetch(mode: .noStore, cache: cache)
    #expect(result.body == "Hello, world")
    #expect(cache.calls.isEmpty)
  }

  @Test func reloadSkipsTheCacheButStores() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.storedResponse(), at: Self.url)
    let result = try await Self.fetch(mode: .reload, cache: cache)
    #expect(result.body == "Hello, world")
    #expect(cache.calls == ["store"])
  }

  @Test(arguments: [CacheMode.forceCache, .onlyIfCached])
  func aStaleResponseIsUsedAsItIsWhenTheModeSays(mode: CacheMode) async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.storedResponse(), at: Self.url, needsValidation: true)
    let result = try await Self.fetch(mode: mode, cache: cache)
    #expect(result.body == "stored")
    #expect(result.network.isEmpty)
  }

  @Test func onlyIfCachedWithNothingStoredIsANetworkError() async throws {
    let result = try await Self.fetch(mode: .onlyIfCached, cache: FakeCachePartition())
    #expect(result.response.isNetworkError)
    #expect(result.network.isEmpty)
  }

  @Test func anUnsafeMethodInvalidates() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.storedResponse(), at: Self.url)
    _ = try await Self.fetch(method: .post, cache: cache)
    #expect(cache.calls == ["lookup", "invalidate", "store"])
  }
}
