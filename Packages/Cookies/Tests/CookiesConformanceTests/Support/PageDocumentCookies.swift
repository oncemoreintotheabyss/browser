import Cookies
import ScriptEngineInterface
import WebURL

/// A page's `document.cookie` as the page glue connects it: `ScriptEngineInterface`'s seam over
/// the page's store, read and written at once through its synchronous calls, as a same-site
/// non-HTTP request.
@MainActor
final class PageDocumentCookies: DocumentCookieAccess {
  private let store: any SynchronousCookieStore

  init(store: any SynchronousCookieStore) {
    self.store = store
  }

  func cookieString(for url: String) -> String {
    guard let url = WebURL(url),
      let cookieString = try? store.cookieStringSynchronously(for: Self.request(url))
    else { return "" }
    let bytes = cookieString.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
    let decoded = String(decoding: bytes, as: UTF8.self)
    return decoded.hasPrefix("\u{FEFF}") ? String(decoded.dropFirst()) : decoded
  }

  func receive(cookieString: String, for url: String) {
    guard let url = WebURL(url) else { return }
    _ = try? store.receiveSynchronously(
      setCookie: WPTPage.isomorphic(cookieString), for: Self.request(url))
  }

  private static func request(_ url: WebURL) -> CookieRequest {
    CookieRequest(url: url, sameSiteStatus: .sameSite, api: .nonHTTP)
  }
}
