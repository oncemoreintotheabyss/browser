import Infra
import WebURL

/// CSP Embedded Enforcement's intersection of two `scheme-source` or `host-source` expressions
/// (section 4.1.5): the more restrictive of each of their parts, when they are similar
/// (4.1.4.3).
///
/// https://w3c.github.io/webappsec-cspee/#intersection-source-expression
enum CSPExpressionIntersection {
  static func intersection(
    _ expressionA: CSPSourceExpression, _ expressionB: CSPSourceExpression, origin: WebURL.Origin
  ) -> CSPSourceExpression? {
    guard isSimilar(expressionA, expressionB, origin: origin) else { return nil }

    let schemeA = CSPPartMatching.scheme(of: expressionA, origin: origin)
    let schemeB = CSPPartMatching.scheme(of: expressionB, origin: origin)
    let moreSecureSchemeB = !CSPPartMatching.schemeMatches(schemeA, schemeB)
    let scheme = !moreSecureSchemeB ? schemeA : schemeB
    switch (expressionA, expressionB) {
    case (.scheme, .scheme):
      return scheme.map(CSPSourceExpression.scheme)
    case (.scheme, .host(var source)):
      source.scheme = scheme
      return .host(source)
    case (.host(var source), .scheme):
      source.scheme = scheme
      return .host(source)
    case (.host(let sourceA), .host(let sourceB)):
      let host = sourceA.hasWildcardHost ? sourceB.host : sourceA.host
      let port: String? =
        if sourceA.port == nil { sourceB.port } else if sourceB.port == nil {
          sourceA.port
        } else if !sourceA.hasWildcardPort && !moreSecureSchemeB { sourceA.port } else {
          sourceB.port
        }
      let path =
        if sourceA.path.isEmpty { sourceB.path } else if sourceB.path.isEmpty {
          sourceA.path
        } else if CSPURLMatching.pathPartMatches(sourceA.path, sourceB.path) { sourceA.path } else {
          sourceB.path
        }
      return .host(CSPHostSource(scheme: scheme, host: host, port: port, path: path))
    default:
      return nil
    }
  }

  /// Source expression similarity (4.1.4.3): could the two expressions match a common URL?
  static func isSimilar(
    _ expressionA: CSPSourceExpression, _ expressionB: CSPSourceExpression, origin: WebURL.Origin
  ) -> Bool {
    let schemeA = CSPPartMatching.scheme(of: expressionA, origin: origin)
    let schemeB = CSPPartMatching.scheme(of: expressionB, origin: origin)
    guard
      CSPPartMatching.schemeMatches(schemeA, schemeB)
        || CSPPartMatching.schemeMatches(schemeB, schemeA)
    else { return false }
    guard case .host(let sourceA) = expressionA, case .host(let sourceB) = expressionB else {
      return true
    }

    if sourceA.hasWildcardHost, sourceB.hasWildcardHost,
      !sourceA.host.isASCIICaseInsensitiveMatch(sourceB.host)
    {
      return false
    }
    if !CSPPartMatching.hostMatches(sourceA.host, sourceB.host),
      !CSPPartMatching.hostMatches(sourceB.host, sourceA.host)
    {
      return false
    }
    if !sourceA.hasWildcardPort, !sourceB.hasWildcardPort,
      !CSPPartMatching.portMatches(sourceA, scheme: schemeA, sourceB, scheme: schemeB),
      !CSPPartMatching.portMatches(sourceB, scheme: schemeB, sourceA, scheme: schemeA)
    {
      return false
    }
    return CSPURLMatching.pathPartMatches(sourceA.path, sourceB.path)
      || CSPURLMatching.pathPartMatches(sourceB.path, sourceA.path)
  }
}
