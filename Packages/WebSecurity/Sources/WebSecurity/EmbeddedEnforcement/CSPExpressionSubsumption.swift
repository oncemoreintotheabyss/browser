import WebURL

/// CSP Embedded Enforcement's source expression subsumption (section 4.2.4): does expression
/// `A` allow everything expression `B` allows?
///
/// https://w3c.github.io/webappsec-cspee/#subsume-source-expressions
enum CSPExpressionSubsumption {
  static func subsumes(
    _ expressionA: CSPSourceExpression, origin originA: WebURL.Origin,
    _ expressionB: CSPSourceExpression, origin originB: WebURL.Origin
  ) -> Bool {
    switch (expressionA, expressionB) {
    case (.hash(let algorithmA, let valueA), .hash(let algorithmB, let valueB)):
      return algorithmA == algorithmB && valueA == valueB
    case (.nonce, .nonce):
      // Value-agnostic, so an embedder cannot probe for the nonce.
      return true
    default:
      break
    }
    guard expressionA.isSchemeOrHost, expressionB.isSchemeOrHost else { return false }

    let schemeA = CSPPartMatching.scheme(of: expressionA, origin: originA)
    let schemeB = CSPPartMatching.scheme(of: expressionB, origin: originB)
    guard CSPPartMatching.schemeMatches(schemeA, schemeB) else { return false }
    guard case .host(let sourceA) = expressionA, case .host(let sourceB) = expressionB else {
      if case .scheme = expressionA { return true }
      return false
    }

    return hostSubsumes(sourceA, sourceB)
      && portSubsumes(sourceA, scheme: schemeA, sourceB, scheme: schemeB)
      && CSPURLMatching.pathPartMatches(sourceA.path, sourceB.path)
  }

  /// A wildcard host in `B` needs one in `A` that covers it.
  private static func hostSubsumes(_ sourceA: CSPHostSource, _ sourceB: CSPHostSource) -> Bool {
    guard sourceB.hasWildcardHost else {
      return CSPPartMatching.hostMatches(sourceA.host, sourceB.host)
    }
    guard sourceA.hasWildcardHost else { return false }

    // Directives are ASCII once parsed, so lowercasing is ASCII lowercasing.
    let hostA = sourceA.host.dropFirst(2).lowercased()
    let hostB = sourceB.host.dropFirst(2).lowercased()
    return sourceA.host == "*" || hostB == hostA || hostB.hasSuffix("." + hostA)
  }

  private static func portSubsumes(
    _ sourceA: CSPHostSource, scheme schemeA: String?,
    _ sourceB: CSPHostSource, scheme schemeB: String?
  ) -> Bool {
    if sourceB.hasWildcardPort { return sourceA.hasWildcardPort }
    return CSPPartMatching.portMatches(sourceA, scheme: schemeA, sourceB, scheme: schemeB)
  }
}
