import WebURL

/// An allowlist: every origin, or source expressions plus the origins `'self'` and `'src'`
/// stood for when it was parsed (Permissions Policy 4.7).
///
/// https://w3c.github.io/webappsec-permissions-policy/#allowlists
public struct PermissionsPolicyAllowlist: Sendable {
  /// The special value `*`.
  public var isAll: Bool
  /// Scheme and host sources.
  public var expressions: [CSPSourceExpression]
  public var selfOrigin: WebURL.Origin?
  public var srcOrigin: WebURL.Origin?

  public init(
    isAll: Bool = false,
    expressions: [CSPSourceExpression] = [],
    selfOrigin: WebURL.Origin? = nil,
    srcOrigin: WebURL.Origin? = nil
  ) {
    self.isAll = isAll
    self.expressions = expressions
    self.selfOrigin = selfOrigin
    self.srcOrigin = srcOrigin
  }

  public static let all = PermissionsPolicyAllowlist(isAll: true)

  /// Does the allowlist match the origin? Without `document.domain`, "same origin-domain" is
  /// "same origin". An expression is matched as CSP matches a URL, against the origin's
  /// serialization parsed as a URL.
  public func matches(_ origin: WebURL.Origin) -> Bool {
    if isAll { return true }
    if let selfOrigin, Origins.isSameOrigin(selfOrigin, origin) { return true }
    if let srcOrigin, Origins.isSameOrigin(srcOrigin, origin) { return true }
    guard case .tuple = origin, let url = WebURL(origin.serialized) else { return false }

    return expressions.contains {
      CSPURLMatching.matches(url, $0, origin: origin, redirectCount: 0)
    }
  }

  /// A permissions-source-expression: a scheme source or a host source.
  static func sourceExpression(_ text: String) -> CSPSourceExpression? {
    switch CSPSourceExpression(parsing: text) {
    case .scheme(let scheme): .scheme(scheme)
    case .host(let host): .host(host)
    default: nil
    }
  }
}

/// HTML's "same origin": two tuple origins with the same scheme, host, and port. An opaque
/// origin is only the same as itself, and this package cannot tell two apart, so never.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#same-origin
enum Origins {
  static func isSameOrigin(_ first: WebURL.Origin, _ second: WebURL.Origin) -> Bool {
    guard case .tuple(let scheme, let host, let port) = first,
      case .tuple(let otherScheme, let otherHost, let otherPort) = second
    else { return false }

    return scheme == otherScheme && host == otherHost && port == otherPort
  }
}
