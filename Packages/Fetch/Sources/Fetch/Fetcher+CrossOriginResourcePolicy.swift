import Cookies
import WebURL

/// An embedder policy value, from `Cross-Origin-Embedder-Policy`.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#embedder-policy-value
public enum EmbedderPolicyValue: String, Sendable, Hashable {
  case credentialless
  case requireCORP = "require-corp"
  case unsafeNone = "unsafe-none"
}

extension Fetcher {
  /// HTTP fetch's "cross-origin resource policy check" step: whether a response to a request
  /// whose response tainting (or the response's type) is "opaque" is blocked. Reporting
  /// violations to the client is not done.
  ///
  /// https://fetch.spec.whatwg.org/#cross-origin-resource-policy-check
  static func isBlockedByResourcePolicy(_ request: Request, _ response: Response) -> Bool {
    guard request.responseTainting == .opaque || response.type == .opaque,
      case .origin(let origin) = request.origin
    else { return false }
    if !resourcePolicyAllows(origin, embedderPolicy: .unsafeNone, response) { return true }
    let embedderPolicy = request.client?.embedderPolicy ?? .unsafeNone
    return !resourcePolicyAllows(origin, embedderPolicy: embedderPolicy, response)
  }

  /// "Cross-origin resource policy internal check", for a fetch that is not a navigation.
  ///
  /// https://fetch.spec.whatwg.org/#cross-origin-resource-policy-internal-check
  static func resourcePolicyAllows(
    _ origin: WebURL.Origin,
    embedderPolicy: EmbedderPolicyValue,
    _ response: Response
  ) -> Bool {
    var policy = response.headerList.get("Cross-Origin-Resource-Policy")
    if !["same-origin", "same-site", "cross-origin"].contains(policy) { policy = nil }
    if policy == nil {
      switch embedderPolicy {
      case .credentialless: if response.requestIncludesCredentials { policy = "same-origin" }
      case .requireCORP: policy = "same-origin"
      case .unsafeNone: break
      }
    }
    guard let url = response.url else { return policy == nil || policy == "cross-origin" }
    switch policy {
    case "same-origin": return SameOrigin.check(origin, url.origin)
    case "same-site":
      let isDowngrade = url.scheme == "https" && !isScheme(origin, "https")
      return isSchemelesslySameSite(origin, url.origin) && !isDowngrade
    default: return true
    }
  }

  private static func isScheme(_ origin: WebURL.Origin, _ scheme: String) -> Bool {
    guard case .tuple(let originScheme, _, _) = origin else { return false }
    return originScheme == scheme
  }

  /// HTML's "schemelessly same site": the same registrable domain (or host). An opaque origin
  /// is never the same as another here, as in `SameOrigin`.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#schemelessly-same-site
  static func isSchemelesslySameSite(_ first: WebURL.Origin, _ second: WebURL.Origin) -> Bool {
    guard let firstSite = Site(first), let secondSite = Site(second) else { return false }
    return firstSite.host == secondSite.host
  }
}
