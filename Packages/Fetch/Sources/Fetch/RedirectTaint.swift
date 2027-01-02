import WebURL

/// A request's redirect-taint: how far its redirects have taken it from its own origin.
///
/// https://fetch.spec.whatwg.org/#concept-request-tainted-origin
enum RedirectTaint: Sendable, Hashable {
  case sameOrigin
  case sameSite
  case crossSite

  /// A redirect taints the request when its URL has another origin, or site, than the URL
  /// before it, and the request's origin is not that of the earlier URL either.
  init(of request: Request) {
    var taint = RedirectTaint.sameOrigin
    for (lastURL, url) in zip(request.urlList, request.urlList.dropFirst()) {
      if !Fetcher.isSameSite(url.origin, lastURL.origin),
        !Self.isSameSite(request.origin, lastURL)
      {
        self = .crossSite
        return
      }
      if !SameOrigin.check(url.origin, lastURL.origin),
        !SameOrigin.check(request.origin, lastURL)
      {
        taint = .sameSite
      }
    }
    self = taint
  }

  private static func isSameSite(_ requestOrigin: RequestOrigin, _ url: WebURL) -> Bool {
    guard case .origin(let origin) = requestOrigin else { return false }
    return Fetcher.isSameSite(origin, url.origin)
  }
}
