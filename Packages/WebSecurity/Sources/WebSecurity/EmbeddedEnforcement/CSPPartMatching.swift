import Infra
import WebURL

/// Matching one source expression's parts against another's, for subsumption and intersection,
/// where CSP's own matching compares a part with a URL.
enum CSPPartMatching {
  /// The expression's scheme: its own, or for a `host-source` without one, the origin's.
  static func scheme(of expression: CSPSourceExpression, origin: WebURL.Origin) -> String? {
    switch expression {
    case .scheme(let scheme): scheme.asciiLowercased()
    case .host(let source): source.scheme.map { $0.asciiLowercased() } ?? originScheme(origin)
    default: nil
    }
  }

  static func originScheme(_ origin: WebURL.Origin) -> String? {
    guard case .tuple(let scheme, _, _) = origin else { return nil }

    return scheme
  }

  /// `scheme-part` match between two expressions' schemes: equal, or `pattern` is the insecure
  /// variant of `scheme` (`http` of `https`, `ws` of `wss`). Not CSP's `ws` matching `http` and
  /// `https`, which is for a WebSocket's URL fetched as one: an expression for `ws` does not
  /// allow `http` resources.
  static func schemeMatches(_ pattern: String?, _ scheme: String?) -> Bool {
    guard let pattern, let scheme else { return pattern == nil && scheme == nil }

    return pattern == scheme || (pattern == "http" && scheme == "https")
      || (pattern == "ws" && scheme == "wss")
  }

  /// `host-part` match between two host parts: `*` matches any host, `*.example.com` its
  /// subdomains, and otherwise the hosts are equal, ignoring ASCII case.
  static func hostMatches(_ pattern: String, _ host: String) -> Bool {
    if pattern == "*" { return true }
    if "*.".isCodeUnitPrefix(of: pattern) {
      let remaining = String(pattern.dropFirst()).asciiLowercased()
      return remaining.isCodeUnitSuffix(of: host.asciiLowercased())
    }
    return pattern.isASCIICaseInsensitiveMatch(host)
  }

  /// `port-part` match between two `host-source`s with their schemes: a wildcard matches every
  /// port; otherwise each port, or its scheme's default, is the same, or `pattern`'s is 80
  /// on an insecure scheme and `source`'s 443 on its secure variant.
  static func portMatches(
    _ pattern: CSPHostSource, scheme patternScheme: String?,
    _ source: CSPHostSource, scheme sourceScheme: String?
  ) -> Bool {
    if pattern.hasWildcardPort { return true }
    let patternPort = port(of: pattern, scheme: patternScheme)
    let sourcePort = port(of: source, scheme: sourceScheme)
    if patternPort == sourcePort { return true }
    return patternPort == 80 && sourcePort == 443
      && ["http", "ws"].contains(patternScheme) && ["https", "wss"].contains(sourceScheme)
  }

  private static func port(of source: CSPHostSource, scheme: String?) -> Int? {
    if let port = source.port { return Int(port) }
    return scheme.flatMap(Scheme.defaultPort).map(Int.init)
  }
}
