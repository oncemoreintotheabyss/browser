import Infra
import WebURL

/// Matching a URL against a source list (sections 6.7.2.7 to 6.7.2.12).
///
/// https://w3c.github.io/webappsec-csp/#matching-urls
enum CSPURLMatching {
  /// Does `url` match `sourceList` in `origin` with `redirectCount`?
  ///
  /// An empty list, and a list holding only `'none'`, match nothing: `'none'` never matches.
  ///
  /// https://w3c.github.io/webappsec-csp/#match-url-to-source-list
  static func matches(
    _ url: WebURL,
    _ sourceList: [CSPSourceExpression],
    origin: WebURL.Origin,
    redirectCount: Int
  ) -> Bool {
    sourceList.contains { matches(url, $0, origin: origin, redirectCount: redirectCount) }
  }

  /// Does `url` match `expression` in `origin` with `redirectCount`?
  ///
  /// https://w3c.github.io/webappsec-csp/#match-url-to-source-expression
  static func matches(
    _ url: WebURL,
    _ expression: CSPSourceExpression,
    origin: WebURL.Origin,
    redirectCount: Int
  ) -> Bool {
    switch expression {
    case .wildcard:
      return Scheme.isHTTP(url.scheme) || originScheme(origin) == url.scheme
    case .scheme(let scheme):
      return schemePartMatches(scheme, url.scheme)
    case .host(let source):
      return hostSourceMatches(url, source, origin: origin, redirectCount: redirectCount)
    case .keyword(.self):
      return selfMatches(url, origin: origin)
    case .keyword, .nonce, .hash:
      return false
    }
  }

  /// Step 3 of matching a URL to a source expression.
  private static func hostSourceMatches(
    _ url: WebURL,
    _ source: CSPHostSource,
    origin: WebURL.Origin,
    redirectCount: Int
  ) -> Bool {
    if let scheme = source.scheme, !schemePartMatches(scheme, url.scheme) { return false }
    guard let host = url.host else { return false }

    if source.scheme == nil {
      guard let originScheme = originScheme(origin), schemePartMatches(originScheme, url.scheme)
      else { return false }
    }
    guard hostPartMatches(source.host, host), portPartMatches(source.port, url) else {
      return false
    }

    if !source.path.isEmpty, redirectCount == 0 {
      return pathPartMatches(source.path, url.path.serialized)
    }
    return true
  }

  /// Step 4: `'self'`, which also allows an upgrade to a secure scheme on the same host.
  private static func selfMatches(_ url: WebURL, origin: WebURL.Origin) -> Bool {
    guard url.scheme != "blob" else { return false }
    guard case .tuple(let originScheme, let originHost, let originPort) = origin else {
      return false
    }

    if case .tuple(let scheme, let host, let port) = url.origin, scheme == originScheme,
      host == originHost, port == originPort
    {
      return true
    }
    guard url.host == originHost else { return false }

    // Ports are nil when they are their scheme's default, so "the same, or the default ports
    // for their respective schemes" is equality.
    guard url.port == originPort else { return false }

    return url.scheme == "https" || url.scheme == "wss"
      || (originScheme == "http" && (url.scheme == "http" || url.scheme == "ws"))
  }

  private static func originScheme(_ origin: WebURL.Origin) -> String? {
    guard case .tuple(let scheme, _, _) = origin else { return nil }

    return scheme
  }

  /// Whether a source's scheme could match a URL's: equal, or an upgrade from `http` to
  /// `https`, or from `ws` to `wss`, `http`, or `https`, or from `wss` to `https`.
  ///
  /// https://w3c.github.io/webappsec-csp/#match-schemes
  static func schemePartMatches(_ pattern: String, _ scheme: String) -> Bool {
    let pattern = pattern.asciiLowercased()
    let scheme = scheme.asciiLowercased()
    switch pattern {
    case scheme: return true
    case "http": return scheme == "https"
    case "ws": return scheme == "wss" || scheme == "http" || scheme == "https"
    case "wss": return scheme == "https"
    default: return false
    }
  }

  /// https://w3c.github.io/webappsec-csp/#match-hosts
  static func hostPartMatches(_ pattern: String, _ host: WebURL.Host) -> Bool {
    guard case .domain(let domain) = host else { return false }

    if pattern == "*" { return true }
    if "*.".isCodeUnitPrefix(of: pattern) {
      let remaining = String(pattern.dropFirst()).asciiLowercased()
      return remaining.isCodeUnitSuffix(of: domain.asciiLowercased())
    }
    return pattern.isASCIICaseInsensitiveMatch(domain)
  }

  /// https://w3c.github.io/webappsec-csp/#match-ports
  static func portPartMatches(_ pattern: String?, _ url: WebURL) -> Bool {
    if pattern == "*" { return true }
    let normalized = pattern.flatMap { Int($0) }
    if normalized == url.port.map(Int.init) { return true }
    if url.port == nil {
      return normalized == Scheme.defaultPort(url.scheme).map(Int.init)
    }
    return false
  }

  /// https://w3c.github.io/webappsec-csp/#match-paths
  static func pathPartMatches(_ pathA: String, _ pathB: String) -> Bool {
    if pathA.isEmpty { return true }
    if pathA == "/", pathB.isEmpty { return true }
    let exactMatch = !"/".isCodeUnitSuffix(of: pathA)
    var listA = pathA.strictlySplit(on: "/")
    let listB = pathB.strictlySplit(on: "/")
    guard listA.count <= listB.count else { return false }
    guard !exactMatch || listA.count == listB.count else { return false }

    if !exactMatch { listA.removeLast() }
    return zip(listA, listB).allSatisfy { pieceA, pieceB in
      PercentDecoding.bytes(pieceA) == PercentDecoding.bytes(pieceB)
    }
  }
}
