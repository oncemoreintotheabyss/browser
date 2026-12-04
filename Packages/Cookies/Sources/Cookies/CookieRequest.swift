public import WebURL

/// What the cookie algorithms need to know about the request a cookie
/// arrives with (the storage model, RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22,
/// 5.7) or is retrieved for (a retrieval, 5.8).
public struct CookieRequest: Sendable {
  /// The request-uri: the request's current URL, or the document's URL for
  /// a non-HTTP API.
  public var url: WebURL

  /// Whether the request is same-site or cross-site (5.2). The caller works
  /// this out from the request's client; `Site` helps.
  public var sameSiteStatus: SameSiteStatus

  /// Whether cookies come and go through HTTP headers or a non-HTTP API
  /// such as `document.cookie`.
  public var api: CookieAPI

  /// The HTTP method, for the "safe" method check of `SameSite=Lax` (5.8.3).
  public var method: String

  /// Whether the request navigates a top-level traversable (5.7 step 18,
  /// 5.8.3): a navigation of a tab, not of a frame.
  public var isTopLevelNavigation: Bool

  public init(
    url: WebURL,
    sameSiteStatus: SameSiteStatus,
    api: CookieAPI = .http,
    method: String = "GET",
    isTopLevelNavigation: Bool = false
  ) {
    self.url = url
    self.sameSiteStatus = sameSiteStatus
    self.api = api
    self.method = method
    self.isTopLevelNavigation = isTopLevelNavigation
  }

  /// Whether the method is "safe" in the HTTP sense (RFC 9110 section 9.2.1).
  var usesSafeMethod: Bool {
    ["GET", "HEAD", "OPTIONS", "TRACE"].contains(method)
  }
}

/// A request's same-site status (5.2).
public enum SameSiteStatus: Sendable, Hashable {
  case sameSite
  case crossSite
}

/// How cookies are being set or read: by HTTP headers, or by a "non-HTTP"
/// API such as `document.cookie`, which may not see or set `HttpOnly`
/// cookies (5.7 step 15, 5.8.3).
public enum CookieAPI: Sendable, Hashable {
  case http
  case nonHTTP
}
