import Cookies
import DOM
import DocumentLoader
import JavaScriptCoreEngine
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's `document.cookie` (`pages/cookies.html`), over the cookie store the page is fetched
/// with.
@MainActor
@Suite struct PageCookieTests {
  /// The attributes the page's script leaves on its `html` element.
  private func attributes(
    cookieStore: (any SynchronousCookieStore)?
  ) async throws -> (before: String?, after: String?) {
    let scripting = PageScripting(
      engine: JavaScriptCoreEngine(),
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer(), cookieStore: cookieStore)
    let fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url("cookies.html"))
    let document = await scripting.run(fetched, environment: .testPage).document
    let dom = document.tree.dom
    let root = try #require(
      dom.descendants(of: document.document).first { dom.localName(of: $0) == "html" })
    return (dom.attribute("data-before", of: root), dom.attribute("data-after", of: root))
  }

  @Test func aScriptReadsAndWritesTheCookieStore() async throws {
    let store = InMemoryCookieStore()
    let request = CookieRequest(
      url: FixtureTransport.url("cookies.html"), sameSiteStatus: .sameSite, api: .http)
    _ = try await store.receive(setCookie: "seen=yes; path=/", for: request)
    _ = try await store.receive(setCookie: "session=secret; HttpOnly; path=/", for: request)

    let read = try await attributes(cookieStore: store)

    #expect(read.before == "seen=yes")
    #expect(read.after?.contains("consent=given") == true)
    #expect(read.after?.contains("theme=dark") == true)
    #expect(read.after?.contains("session") == false)
    let sent = try await store.cookieString(for: request)
    #expect(sent.contains("consent=given") && sent.contains("session=secret"))
  }

  @Test func withoutACookieStoreItIsEmpty() async throws {
    let read = try await attributes(cookieStore: nil)
    #expect(read.before?.isEmpty == true)
    #expect(read.after?.isEmpty == true)
  }

  @Test func aPagesCookieStoreIsItsFetchers() throws {
    let store = InMemoryCookieStore()
    let engine = SwiftEngine(cookieStore: store)
    let fetcher = DocumentFetcher(transport: engine.transport)
    #expect(fetcher.documentCookieStore as? InMemoryCookieStore === store)
  }
}
