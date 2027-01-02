import Cookies
import CookiesTestSupport
import DOM
import DocumentCookies
import Testing

/// A framed document's `cookie` attribute: its `SameSite` cookies are there only when every
/// document it is framed in is on its site.
@MainActor
struct FramedDocumentCookiesTests {
  nonisolated private static let url = "https://www.example.com/frame"
  nonisolated private static let own = DocumentOrigin.tuple("https://www.example.com")
  nonisolated private static let sameSite = DocumentOrigin.tuple("https://example.com")
  nonisolated private static let other = DocumentOrigin.tuple("https://other.test")

  private func stored() async throws -> InMemoryCookieStore {
    let store = InMemoryCookieStore()
    for cookie in ["s=1; SameSite=Strict", "l=1; SameSite=Lax", "n=1; SameSite=None; Secure"] {
      try await store.receive(setCookie: cookie, for: StoreHarness.request(Self.url))
    }
    return store
  }

  /// A document's origins, its own first and the top-level one's last.
  nonisolated static let firstParty: [[DocumentOrigin]] = [[own], [own, sameSite, own]]
  nonisolated static let thirdParty: [[DocumentOrigin]] = [
    [own, other],
    // On the site of the page, but inside another site's frame.
    [own, other, own],
    // Sandboxed, or inside a sandboxed frame.
    [.opaque(OpaqueOriginID()), own], [own, .opaque(OpaqueOriginID()), own],
    // The same host without TLS is another site.
    [own, .tuple("http://www.example.com")],
  ]

  @Test(arguments: firstParty)
  func aDocumentAmongItsOwnSiteHasThemAll(origins: [DocumentOrigin]) async throws {
    let cookies = StoredDocumentCookies(store: try await stored())
    #expect(cookies.cookieString(for: Self.url, origins: origins) == "s=1; l=1; n=1")
    cookies.receive(cookieString: "s=2; SameSite=Strict", for: Self.url, origins: origins)
    #expect(cookies.cookieString(for: Self.url, origins: origins).contains("s=2"))
  }

  @Test(arguments: thirdParty)
  func aDocumentWithAnotherSiteAboveItNeitherReadsNorSetsThem(
    origins: [DocumentOrigin]
  ) async throws {
    let cookies = StoredDocumentCookies(store: try await stored())
    #expect(cookies.cookieString(for: Self.url, origins: origins) == "n=1")
    cookies.receive(cookieString: "s=2; SameSite=Strict", for: Self.url, origins: origins)
    cookies.receive(cookieString: "m=2; SameSite=None; Secure", for: Self.url, origins: origins)
    #expect(
      cookies.cookieString(for: Self.url, origins: [Self.own]) == "s=1; l=1; n=1; m=2")
  }
}
