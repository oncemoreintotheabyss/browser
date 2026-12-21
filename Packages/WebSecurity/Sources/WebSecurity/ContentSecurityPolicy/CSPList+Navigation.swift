import Infra
import WebURL

/// The checks HTML runs for navigations, `<base>`, and WebRTC (sections 4.2.4, 4.2.5, 4.3, and
/// 6.3.1).
extension CSPList {
  /// Should the navigation request be blocked by Content Security Policy? `form-action` for a
  /// form submission, then the inline check of a `javascript:` URL. Run it on the CSP list of
  /// the document that starts the navigation.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-navigation-request
  public func shouldBlockNavigation(
    _ request: CSPRequest,
    isFormSubmission: Bool
  ) -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    for policy in policies {
      guard isFormSubmission, let directive = policy.directive(named: "form-action") else {
        continue
      }

      let matches = CSPURLMatching.matches(
        request.currentURL,
        directive.sourceList,
        origin: selfOrigin,
        redirectCount: request.redirectCount
      )
      if !matches {
        result.add(
          CSPViolation(
            policy: policy, effectiveDirective: "form-action", resource: .url(request.url))
        )
      }
    }
    if !result.isBlocked, request.currentURL.scheme == "javascript" {
      let inline = inlineCheck(nil, type: .navigation, source: request.currentURL.serialized)
      result.isBlocked = inline.isBlocked
      result.violations += inline.violations
    }
    return result
  }

  /// The `frame-ancestors` navigation response check, run on the CSP list of the response
  /// being navigated to. `ancestorOrigins` are the origins of the target's container
  /// documents, from its parent to the top; empty when the target is not a child navigable.
  /// An opaque origin matches nothing, as its serialization `null` does not parse as a URL.
  ///
  /// https://w3c.github.io/webappsec-csp/#frame-ancestors-navigation-response
  public func shouldBlockNavigationResponse(
    at responseURL: WebURL,
    ancestorOrigins: [WebURL.Origin]
  ) -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    guard !LocalScheme.isLocal(responseURL) else { return result }

    for policy in policies {
      guard let directive = policy.directive(named: "frame-ancestors") else { continue }

      let allowed = ancestorOrigins.allSatisfy { origin in
        guard let url = WebURL(origin.serialized) else { return false }

        return CSPURLMatching.matches(
          url, directive.sourceList, origin: selfOrigin, redirectCount: 0)
      }
      if !allowed {
        result.add(
          CSPViolation(
            policy: policy, effectiveDirective: "frame-ancestors", resource: .url(responseURL))
        )
      }
    }
    return result
  }

  /// Is `base` allowed for the document? HTML calls this when setting a `<base>` element's
  /// frozen base URL.
  ///
  /// https://w3c.github.io/webappsec-csp/#allow-base-for-document
  public func shouldBlockBase(_ base: WebURL) -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    for policy in policies {
      guard let directive = policy.directive(named: "base-uri"),
        !CSPURLMatching.matches(base, directive.sourceList, origin: selfOrigin, redirectCount: 0)
      else { continue }

      result.add(CSPViolation(policy: policy, effectiveDirective: "base-uri", resource: .inline))
      if result.isBlocked { return result }
    }
    return result
  }

  /// Should an RTC connection be blocked? By any enforced `webrtc` directive whose value is not
  /// exactly `'allow'`.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-rtc-connection
  public var shouldBlockRTCConnection: Bool {
    policies.contains { policy in
      guard policy.disposition == .enforce, let directive = policy.directive(named: "webrtc") else {
        return false
      }

      return !(directive.value.count == 1 && directive.value[0].asciiLowercased() == "'allow'")
    }
  }
}
