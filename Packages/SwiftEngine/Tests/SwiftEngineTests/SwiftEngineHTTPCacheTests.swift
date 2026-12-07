import Cookies
import DocumentLoader
import Fetch
import Testing
import WebSecurity

@testable import SwiftEngine

/// An engine given an HTTP cache fetches through Fetch with it, beside its
/// cookie and HSTS stores.
@Suite struct SwiftEngineHTTPCacheTests {
  /// A cache that keeps nothing, so the test can check which one the engine
  /// holds.
  final class EmptyCache: HTTPCachePartition {
    func storedResponse(for request: Request) async -> StoredResponse? { nil }

    func store(_ response: Response, for request: Request) async -> Response { response }

    func freshen(_ storedResponse: StoredResponse, with notModified: Response, for request: Request)
      async -> Response
    { storedResponse.response }

    func invalidate(for request: Request, response: Response) async {}
  }

  @Test func fetchesWithTheCacheItIsGiven() throws {
    let cache = EmptyCache()

    let engine = SwiftEngine(
      cookieStore: InMemoryCookieStore(), hstsStore: InMemoryHSTSStore(), httpCache: cache)

    let transport = try #require(engine.transport as? FetchTransport)
    #expect(transport.fetcher.httpCache as? EmptyCache === cache)
  }
}
