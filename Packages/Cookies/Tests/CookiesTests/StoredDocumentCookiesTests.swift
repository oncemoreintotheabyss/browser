import Cookies
import CookiesTestSupport
import DOM
import DocumentCookies
import Testing

/// A document's `cookie` attribute over a store: text, where the store holds bytes.
@MainActor
struct StoredDocumentCookiesTests {
  private let url = "https://www.example.com/a/b"
  private let origins = [DocumentOrigin.tuple("https://www.example.com")]
  private let store = InMemoryCookieStore()
  private var cookies: StoredDocumentCookies { StoredDocumentCookies(store: store) }

  @Test
  func aWrittenCookieIsReadBackAndSentWithRequests() async throws {
    cookies.receive(cookieString: "a=1; Path=/", for: url, origins: origins)
    #expect(cookies.cookieString(for: url, origins: origins) == "a=1")
    #expect(try await store.cookieString(for: StoreHarness.request(url)) == "a=1")
  }

  @Test
  func textIsStoredAsUTF8AndDecodedWhenRead() async throws {
    cookies.receive(cookieString: "a=\u{2713}", for: url, origins: origins)
    #expect(cookies.cookieString(for: url, origins: origins) == "a=\u{2713}")
    let sent = try await store.cookieString(for: StoreHarness.request(url))
    #expect(sent == "a=\u{E2}\u{9C}\u{93}")
  }

  @Test
  func aByteOrderMarkThatStartsTheCookieStringIsRemoved() {
    cookies.receive(cookieString: "\u{FEFF}a=1", for: url, origins: origins)
    #expect(cookies.cookieString(for: url, origins: origins) == "a=1")
  }

  @Test
  func anHTTPOnlyCookieIsNeitherReadNorReplaced() async throws {
    try await store.receive(setCookie: "h=1; HttpOnly", for: StoreHarness.request(url))
    cookies.receive(cookieString: "h=2", for: url, origins: origins)
    #expect(cookies.cookieString(for: url, origins: origins).isEmpty)
    #expect(try await store.cookieString(for: StoreHarness.request(url)) == "h=1")
  }

  @Test
  func aURLThatDoesNotParseHasNoCookies() {
    cookies.receive(cookieString: "a=1", for: "not a URL", origins: origins)
    #expect(cookies.cookieString(for: "not a URL", origins: origins).isEmpty)
  }
}
