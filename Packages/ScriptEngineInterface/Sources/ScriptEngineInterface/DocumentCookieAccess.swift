public import DOM

/// Where a document's `cookie` attribute goes: the page's cookies, through the cookie store's
/// non-HTTP API, as a cookie string.
///
/// The engine decides whether the document is cookie-averse, and reads "" and ignores writes
/// when it is; the page runs the cookie store's algorithms for the document's URL. Both are
/// synchronous, as the attribute is.
///
/// `origins` are the document's own origin and those of the documents it is framed in, its
/// parent's next and the top-level one's last. Its site for cookies comes from them, which
/// decides whether `SameSite` cookies are there for it.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#concept-settings-object-site-for-cookies
/// https://html.spec.whatwg.org/multipage/dom.html#dom-document-cookie
@MainActor
public protocol DocumentCookieAccess: AnyObject {
  /// The cookie-string for `url`, for a non-HTTP API, decoded as UTF-8 with BOM removal.
  ///
  /// https://httpwg.org/http-extensions/draft-ietf-httpbis-rfc6265bis.html#name-retrieve-cookies
  func cookieString(for url: String, origins: [DocumentOrigin]) -> String

  /// Receives `cookieString`, as a `Set-Cookie` header's value from a non-HTTP API, for `url`.
  ///
  /// https://httpwg.org/http-extensions/draft-ietf-httpbis-rfc6265bis.html#name-storage-model
  func receive(cookieString: String, for url: String, origins: [DocumentOrigin])
}
