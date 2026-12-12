import Cookies
import WebURL

extension Fetcher {
  /// "Append the Fetch metadata headers for a request": `Sec-Fetch-Dest`, `Sec-Fetch-Mode`,
  /// `Sec-Fetch-Site`, and `Sec-Fetch-User`, set (not appended) for a potentially
  /// trustworthy URL only.
  ///
  /// https://w3c.github.io/webappsec-fetch-metadata/#abstract-opdef-append-the-fetch-metadata-headers-for-a-request
  static func appendFetchMetadata(_ request: inout Request) {
    guard SecureContext.isPotentiallyTrustworthy(request.currentURL) else { return }
    let destination = request.destination == .none ? "empty" : request.destination.rawValue
    request.headerList.set(name: "Sec-Fetch-Dest", value: destination)
    request.headerList.set(name: "Sec-Fetch-Mode", value: request.mode.rawValue)
    request.headerList.set(name: "Sec-Fetch-Site", value: fetchSite(request))
    if request.isNavigationRequest, request.userActivation {
      request.headerList.set(name: "Sec-Fetch-User", value: "?1")
    }
  }

  /// "Set the `Sec-Fetch-Site` header": `none` for a navigation the user made through the
  /// browser; otherwise the furthest any URL in the URL list is from the request's origin.
  ///
  /// https://w3c.github.io/webappsec-fetch-metadata/#abstract-opdef-set-site
  static func fetchSite(_ request: Request) -> String {
    if request.isNavigationRequest, request.isBrowserInitiated { return "none" }
    var site = "same-origin"
    for url in request.urlList where !SameOrigin.check(request.origin, url) {
      site = "cross-site"
      guard case .origin(let origin) = request.origin, isSameSite(origin, url.origin) else {
        break
      }
      site = "same-site"
    }
    return site
  }

  /// HTML's "same site": the same scheme and registrable domain (or host).
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#same-site
  static func isSameSite(_ first: WebURL.Origin, _ second: WebURL.Origin) -> Bool {
    guard let firstSite = Site(first), let secondSite = Site(second) else { return false }
    return firstSite == secondSite
  }
}
