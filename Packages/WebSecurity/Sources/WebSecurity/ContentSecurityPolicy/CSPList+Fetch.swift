import WebURL

/// The checks Fetch runs (section 4.1).
///
/// https://w3c.github.io/webappsec-csp/#fetch-integration
extension CSPList {
  /// Should the request be blocked by Content Security Policy? Main fetch calls this before
  /// the request goes to the network, and again for each redirect. Report-only policies are not
  /// consulted here; `reportViolations(for:)` covers them.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-request
  public func shouldBlock(_ request: CSPRequest) -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    for policy in policies where policy.disposition == .enforce {
      if let directive = violatedDirective(request, policy) {
        result.add(violation(for: request, policy: policy, directive: directive))
      }
    }
    return result
  }

  /// Report Content Security Policy violations for the request: the report-only policies'
  /// violations, which never block.
  ///
  /// https://w3c.github.io/webappsec-csp/#report-for-request
  public func reportViolations(for request: CSPRequest) -> [CSPViolation] {
    policies.filter { $0.disposition == .report }.compactMap { policy in
      violatedDirective(request, policy).map {
        violation(for: request, policy: policy, directive: $0)
      }
    }
  }

  /// Should the response, at `responseURL`, to the request be blocked by Content Security
  /// Policy? Main fetch calls this once the response is in.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-response
  public func shouldBlock(responseAt responseURL: WebURL, to request: CSPRequest) -> CSPCheckResult
  {
    var result = CSPCheckResult.allowed
    for policy in policies {
      for directive in policy.directives
      where directive.blocksResponse(
        at: responseURL,
        to: request,
        policy: policy,
        selfOrigin: selfOrigin
      ) {
        result.add(violation(for: request, policy: policy, directive: directive))
      }
    }
    return result
  }

  /// Does the request violate the policy? The last directive that blocks it, or nil.
  ///
  /// https://w3c.github.io/webappsec-csp/#does-request-violate-policy
  func violatedDirective(_ request: CSPRequest, _ policy: ContentSecurityPolicy) -> CSPDirective? {
    if request.initiator == .prefetch {
      return resourceHintViolatedDirective(request, policy)
    }
    return policy.directives.last {
      $0.blocksRequest(request, policy: policy, selfOrigin: selfOrigin)
    }
  }

  /// A resource hint violates a policy only when no fetch directive would allow it, and then
  /// it violates `default-src`.
  ///
  /// https://w3c.github.io/webappsec-csp/#does-resource-hint-violate-policy
  private func resourceHintViolatedDirective(
    _ request: CSPRequest,
    _ policy: ContentSecurityPolicy
  ) -> CSPDirective? {
    guard let defaultDirective = policy.directive(named: "default-src") else { return nil }

    let allowed = policy.directives.contains { directive in
      Self.resourceHintDirectives.contains(directive.name)
        && CSPURLMatching.matches(
          request.currentURL,
          directive.sourceList,
          origin: selfOrigin,
          redirectCount: request.redirectCount
        )
    }
    return allowed ? nil : defaultDirective
  }

  private static let resourceHintDirectives: Set<String> = [
    "child-src", "connect-src", "font-src", "frame-src", "img-src", "manifest-src", "media-src",
    "object-src", "script-src", "script-src-elem", "style-src", "style-src-elem", "worker-src",
  ]

  /// Create a violation object for the request and policy: the effective directive, and the
  /// request's first URL as the resource (section 2.4.2).
  ///
  /// https://w3c.github.io/webappsec-csp/#create-violation-for-request
  private func violation(
    for request: CSPRequest,
    policy: ContentSecurityPolicy,
    directive: CSPDirective
  ) -> CSPViolation {
    let effective = CSPEffectiveDirective.forRequest(
      destination: request.destination,
      initiator: request.initiator
    )
    return CSPViolation(
      policy: policy,
      effectiveDirective: effective ?? directive.name,
      resource: reportedResource(of: request)
    )
  }

  /// The request's first URL, or only its origin when the request navigates a frame to another
  /// origin, as every engine reports it: the frame may have been navigated there by its own
  /// document, whose URLs the page must not learn.
  private func reportedResource(of request: CSPRequest) -> CSPViolation.Resource {
    guard request.destination == .iframe || request.destination == .frame,
      Scheme.isHTTP(request.url.scheme), !Origins.isSameOrigin(request.url.origin, selfOrigin)
    else { return .url(request.url) }
    return .origin(request.url.origin.serialized)
  }
}
