import Cookies
import DocumentLoader
import Testing
import WebSecurity

@testable import SwiftEngine

/// An engine given an HSTS store fetches through Fetch with it, beside its
/// cookie store.
@Suite struct SwiftEngineHSTSTests {
  @Test func fetchesWithTheStoresItIsGiven() throws {
    let cookieStore = InMemoryCookieStore()
    let hstsStore = InMemoryHSTSStore()

    let engine = SwiftEngine(cookieStore: cookieStore, hstsStore: hstsStore)

    let transport = try #require(engine.transport as? FetchTransport)
    #expect(transport.fetcher.cookieStore as? InMemoryCookieStore === cookieStore)
    #expect(transport.fetcher.hstsStore as? InMemoryHSTSStore === hstsStore)
  }
}
