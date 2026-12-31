public import Cookies
import Infra
public import ScriptEngineInterface
import WebURL

/// A page's `document.cookie` over a cookie store: `ScriptEngineInterface`'s seam, read and
/// written at once through the store's synchronous calls, as a same-site non-HTTP request.
///
/// A store that throws reads as "" and drops the write, since the attribute has no error to
/// give a script.
@MainActor
public final class StoredDocumentCookies: DocumentCookieAccess {
  private let store: any SynchronousCookieStore

  public init(store: any SynchronousCookieStore) {
    self.store = store
  }

  public func cookieString(for url: String) -> String {
    guard let url = WebURL(url),
      let cookieString = try? store.cookieStringSynchronously(for: Self.request(url))
    else { return "" }
    let decoded = String(decoding: cookieString.isomorphicEncoded(), as: UTF8.self)
    return decoded.hasPrefix("\u{FEFF}") ? String(decoded.dropFirst()) : decoded
  }

  public func receive(cookieString: String, for url: String) {
    guard let url = WebURL(url) else { return }
    let bytes = Array(cookieString.utf8)
    _ = try? store.receiveSynchronously(
      setCookie: bytes.isomorphicDecoded(), for: Self.request(url))
  }

  private static func request(_ url: WebURL) -> CookieRequest {
    CookieRequest(url: url, sameSiteStatus: .sameSite, api: .nonHTTP)
  }
}
