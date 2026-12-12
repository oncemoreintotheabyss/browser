import Testing

@testable import Fetch

/// When the request that validates a stored response gets a network error, the cache
/// partition may answer with the stored response, stale (RFC 9111 section 4.2.4).
@Suite struct StaleOnNetworkErrorTests {
  /// `fixture.test/missing` has no fixture, so the network fails.
  static let url = "https://fixture.test/missing"

  @Test func theCacheMayAnswerAFailedValidation() async throws {
    let cache = FakeCachePartition()
    cache.preload(HTTPCacheStepsTests.storedResponse(), at: Self.url, needsValidation: true)
    let result = try await HTTPCacheStepsTests.fetch("missing", cache: cache)
    #expect(result.body == "stored")
    #expect(result.network.count == 1)
    #expect(cache.calls == ["lookup", "serve stale"])
  }

  @Test func aMissThatFailsIsANetworkError() async throws {
    let cache = FakeCachePartition()
    let result = try await HTTPCacheStepsTests.fetch("missing", cache: cache)
    #expect(result.response.isNetworkError)
    #expect(cache.calls == ["lookup"])
  }
}
