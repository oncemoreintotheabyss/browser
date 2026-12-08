import Cookies
import DocumentLoader
import Testing

@testable import SwiftEngine

/// An engine given a cookie store fetches through Fetch with that store, so
/// pages send and store cookies.
@Suite struct SwiftEngineCookieTests {
  @Test func fetchesWithTheCookieStoreItIsGiven() throws {
    let store = InMemoryCookieStore()

    let engine = SwiftEngine(cookieStore: store)

    let transport = try #require(engine.transport as? FetchTransport)
    #expect(transport.fetcher.cookieStore as? InMemoryCookieStore === store)
  }
}
