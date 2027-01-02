public import Cookies
public import DOM
import Infra
public import ScriptEngineInterface
import WebURL

/// A page's `document.cookie` over a cookie store: `ScriptEngineInterface`'s seam, read and
/// written at once through the store's synchronous calls, as a non-HTTP request from the
/// document: one that is, or is framed in, a document of another site has no `SameSite` cookies
/// but `None`.
///
/// A store that throws reads as "" and drops the write, since the attribute has no error to
/// give a script.
@MainActor
public final class StoredDocumentCookies: DocumentCookieAccess {
  private let store: any SynchronousCookieStore

  public init(store: any SynchronousCookieStore) {
    self.store = store
  }

  public func cookieString(for url: String, origins: [DocumentOrigin]) -> String {
    guard let url = WebURL(url),
      let cookieString = try? store.cookieStringSynchronously(for: Self.request(url, origins))
    else { return "" }
    let decoded = String(decoding: cookieString.isomorphicEncoded(), as: UTF8.self)
    return decoded.hasPrefix("\u{FEFF}") ? String(decoded.dropFirst()) : decoded
  }

  public func receive(cookieString: String, for url: String, origins: [DocumentOrigin]) {
    guard let url = WebURL(url) else { return }
    let bytes = Array(cookieString.utf8)
    _ = try? store.receiveSynchronously(
      setCookie: bytes.isomorphicDecoded(), for: Self.request(url, origins))
  }

  private static func request(_ url: WebURL, _ origins: [DocumentOrigin]) -> CookieRequest {
    let siteForCookies = WebURL.Origin.siteForCookies(
      ofDocumentWithOrigins: origins.map(origin))
    return CookieRequest(
      url: url, sameSiteStatus: SameSiteStatus(url: url, siteForCookies: siteForCookies),
      api: .nonHTTP)
  }

  private static func origin(_ origin: DocumentOrigin) -> WebURL.Origin {
    guard case .tuple(let serialized) = origin else { return .opaque }
    return WebURL(serialized)?.origin ?? .opaque
  }
}
