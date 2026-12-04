import WebURL

/// HTML's "same origin" for the origins Fetch compares. `WebURL.Origin` is not `Equatable`,
/// because opaque origins need an identity it does not carry; here an opaque origin is never
/// the same as another, which is right for every origin Fetch computes from a URL.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#same-origin
enum SameOrigin {
  static func check(_ first: WebURL.Origin, _ second: WebURL.Origin) -> Bool {
    guard case .tuple(let firstScheme, let firstHost, let firstPort) = first,
      case .tuple(let secondScheme, let secondHost, let secondPort) = second
    else { return false }
    return firstScheme == secondScheme && firstHost == secondHost && firstPort == secondPort
  }

  /// A request's origin against a URL's: "client" is never the same.
  static func check(_ requestOrigin: RequestOrigin, _ url: WebURL) -> Bool {
    guard case .origin(let origin) = requestOrigin else { return false }
    return check(origin, url.origin)
  }
}

/// Secure Contexts' "potentially trustworthy URL" and "potentially trustworthy origin".
///
/// https://w3c.github.io/webappsec-secure-contexts/#is-url-trustworthy
enum SecureContext {
  static func isPotentiallyTrustworthy(_ url: WebURL) -> Bool {
    if url.serialized == "about:blank" || url.serialized == "about:srcdoc" { return true }
    if url.scheme == "data" { return true }
    return isPotentiallyTrustworthy(url.origin, scheme: url.scheme)
  }

  /// https://w3c.github.io/webappsec-secure-contexts/#is-origin-trustworthy
  static func isPotentiallyTrustworthy(_ origin: WebURL.Origin, scheme: String) -> Bool {
    guard case .tuple(let originScheme, let host, _) = origin else {
      // An opaque origin is not, but a `file` URL's origin is opaque here (WebURL leaves it to
      // the implementation), and step 6 trusts the `file` scheme.
      return scheme == "file"
    }
    if ["https", "wss"].contains(originScheme) { return true }
    switch host {
    case .ipv4(let address): return address.value >> 24 == 127
    case .ipv6(let address): return address.pieces == [0, 0, 0, 0, 0, 0, 0, 1]
    case .domain(let domain):
      return domain == "localhost" || domain.hasSuffix(".localhost")
    default: return false
    }
  }
}
