import WebURL

/// The fetch directives' pre-request and post-request checks (section 6.1).
///
/// `default-src` and `child-src` run the check of the effective directive with their own value;
/// every other fetch directive runs its own. A directive runs only when it is the first in the
/// effective directive's fallback list that the policy has.
///
/// https://w3c.github.io/webappsec-csp/#directives-fetch
extension CSPDirective {
  /// The pre-request check: is the request, at its current URL, blocked by this directive?
  func blocksRequest(
    _ request: CSPRequest,
    policy: ContentSecurityPolicy,
    selfOrigin: WebURL.Origin
  ) -> Bool {
    blocks(request, url: request.currentURL, policy: policy, selfOrigin: selfOrigin)
  }

  /// The post-request check: is the response, at `responseURL`, blocked by this directive? The
  /// script directives' "potentially report hash" step is left to the caller, which has the
  /// body.
  func blocksResponse(
    at responseURL: WebURL,
    to request: CSPRequest,
    policy: ContentSecurityPolicy,
    selfOrigin: WebURL.Origin
  ) -> Bool {
    blocks(request, url: responseURL, policy: policy, selfOrigin: selfOrigin)
  }

  /// The pre-request and post-request checks differ only in the URL they match.
  private func blocks(
    _ request: CSPRequest,
    url: WebURL,
    policy: ContentSecurityPolicy,
    selfOrigin: WebURL.Origin
  ) -> Bool {
    let effective = CSPEffectiveDirective.forRequest(
      destination: request.destination,
      initiator: request.initiator
    )
    guard let effective, CSPEffectiveDirective.shouldExecute(effective, name, in: policy) else {
      return false
    }

    let algorithm = name == "default-src" || name == "child-src" ? effective : name
    let urlMatches = CSPURLMatching.matches(
      url,
      sourceList,
      origin: selfOrigin,
      redirectCount: request.redirectCount
    )
    switch algorithm {
    case "script-src", "script-src-elem":
      return scriptBlocks(request, urlMatches: urlMatches)
    case "style-src", "style-src-elem":
      return !CSPMetadataMatching.nonceMatches(request.nonce, sourceList) && !urlMatches
    default:
      return !urlMatches
    }
  }

  /// The script directives' checks (section 6.7.1): a matching nonce or integrity metadata
  /// allows the request; `'strict-dynamic'` allows only what the parser did not insert, and
  /// turns off URL matching.
  ///
  /// https://w3c.github.io/webappsec-csp/#script-pre-request
  private func scriptBlocks(_ request: CSPRequest, urlMatches: Bool) -> Bool {
    guard request.destination.isScriptLike else { return false }
    if CSPMetadataMatching.nonceMatches(request.nonce, sourceList) { return false }
    if CSPMetadataMatching.integrityMatches(request.integrityMetadata, sourceList) {
      return false
    }
    if contains(.strictDynamic) { return request.parserMetadata == .parserInserted }
    return !urlMatches
  }
}
