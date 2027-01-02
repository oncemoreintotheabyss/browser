import Cookies
import Infra
import WebURL

extension Fetcher {
  /// HTTP-network-or-cache fetch step 13's includeCredentials: the credentials mode is
  /// "include", or "same-origin" with response tainting "basic".
  static func includesCredentials(_ request: Request) -> Bool {
    switch request.credentialsMode {
    case .include: true
    case .sameOrigin: request.responseTainting == .basic
    case .omit: false
    }
  }

  /// What the cookie store needs to know about the request at its current URL: whether it is
  /// same-site with its client's site for cookies (a request with no client, such as one from
  /// the address bar, is same-site; RFC 6265bis 5.2), and was not redirected through another
  /// site (Fetch's "determine the same-site mode"). A top-level traversable's navigation is a
  /// navigation request for a document.
  ///
  /// https://fetch.spec.whatwg.org/#determine-the-same-site-mode
  static func cookieRequest(for request: Request) -> CookieRequest {
    let url = request.currentURL
    let isCrossSiteTainted = RedirectTaint(of: request) == .crossSite
    return CookieRequest(
      url: url,
      sameSiteStatus: isCrossSiteTainted
        ? .crossSite : SameSiteStatus(url: url, siteForCookies: request.client?.siteForCookies),
      api: .http,
      method: request.method.rawValue,
      isTopLevelNavigation: request.isTopLevelNavigation
    )
  }

  /// "Append a request `Cookie` header". Without a store, or when the store fails, no
  /// cookies are sent.
  ///
  /// https://fetch.spec.whatwg.org/#append-a-request-cookie-header
  func appendCookie(_ request: inout Request) async {
    guard let cookieStore else { return }
    let value = (try? await cookieStore.cookieString(for: Self.cookieRequest(for: request))) ?? ""
    guard !value.isEmpty else { return }
    request.headerList.append(name: "Cookie", value: value)
  }

  /// "Parse and store response `Set-Cookie` headers": each value on its own, never combined.
  /// A value the store refuses or fails on is skipped.
  ///
  /// https://fetch.spec.whatwg.org/#parse-and-store-response-set-cookie-headers
  func storeSetCookies(of response: Response, for request: Request) async {
    guard let cookieStore else { return }
    let cookieRequest = Self.cookieRequest(for: request)
    for header in response.headerList
    where header.name.isASCIICaseInsensitiveMatch("Set-Cookie") {
      _ = try? await cookieStore.receive(setCookie: header.value, for: cookieRequest)
    }
  }
}
