import Cookies
import DocumentLoader
import Fetch
import Testing
import WebSecurity

@testable import SwiftEngine

/// An engine given a proxy credential provider fetches through a network
/// that asks it when a proxy wants credentials, beside its stores.
@Suite struct SwiftEngineProxyCredentialsTests {
  /// A provider that never answers, so the test can check which one the
  /// engine's network holds.
  final class SilentProvider: ProxyCredentialProvider {
    func credential(
      for proxy: ProxyServer, challenges: [AuthenticationChallenge], rejected: ProxyCredential?
    ) async -> ProxyCredential? { nil }

    func accept(_ credential: ProxyCredential, for proxy: ProxyServer) async {}
  }

  @Test func fetchesThroughANetworkThatAsksTheProvider() throws {
    let provider = SilentProvider()
    let cache = SwiftEngineHTTPCacheTests.EmptyCache()

    let engine = SwiftEngine(
      cookieStore: InMemoryCookieStore(), hstsStore: InMemoryHSTSStore(), httpCache: cache,
      proxyCredentials: provider)

    let transport = try #require(engine.transport as? FetchTransport)
    let network = try #require(transport.fetcher.network as? NetworkFrameworkHTTP)
    #expect(network.proxyCredentials as? SilentProvider === provider)
    #expect(transport.fetcher.httpCache as? SwiftEngineHTTPCacheTests.EmptyCache === cache)
  }
}
