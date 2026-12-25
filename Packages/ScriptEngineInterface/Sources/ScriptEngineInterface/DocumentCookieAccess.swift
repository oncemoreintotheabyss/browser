/// Where a document's `cookie` attribute goes: the page's cookies, through the cookie store's
/// non-HTTP API, as a cookie string.
///
/// The engine decides whether the document is cookie-averse, and reads "" and ignores writes
/// when it is; the page runs the cookie store's algorithms for the document's URL. Both are
/// synchronous, as the attribute is.
///
/// https://html.spec.whatwg.org/multipage/dom.html#dom-document-cookie
@MainActor
public protocol DocumentCookieAccess: AnyObject {
  /// The cookie-string for `url`, for a non-HTTP API, decoded as UTF-8 with BOM removal.
  ///
  /// https://httpwg.org/http-extensions/draft-ietf-httpbis-rfc6265bis.html#name-retrieve-cookies
  func cookieString(for url: String) -> String

  /// Receives `cookieString`, as a `Set-Cookie` header's value from a non-HTTP API, for `url`.
  ///
  /// https://httpwg.org/http-extensions/draft-ietf-httpbis-rfc6265bis.html#name-storage-model
  func receive(cookieString: String, for url: String)
}
