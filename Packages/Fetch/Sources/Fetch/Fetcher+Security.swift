import WebSecurity
import WebURL

extension Fetcher {
  /// Main fetch steps 4 to 6, on every request and redirect: report the client's report-only
  /// CSP violations, upgrade the request as upgrade-insecure-requests asks (with its header for
  /// a navigation), then upgrade a mixed content request.
  ///
  /// https://fetch.spec.whatwg.org/#main-fetch
  func applySecurityUpgrades(_ request: inout Request) async {
    if request.isNavigationRequest {
      let isPreloaded = await hstsStore?.isPreloaded(request.currentURL.host) ?? false
      Self.setUpgradeInsecureRequestsHeader(&request, isPreloadableHSTSHost: isPreloaded)
    }
    guard let client = request.client else { return }

    await Self.report(client.cspList.reportViolations(for: request.cspRequest), to: client)
    request.currentURL = client.insecureRequestsPolicy.upgraded(
      request.currentURL,
      isNavigation: request.isNavigationRequest,
      isFormSubmission: request.isFormSubmission,
      targetIsNested: request.destination != .document
    )
    request.currentURL = client.mixedContent.upgraded(
      request.currentURL,
      destination: request.securityDestination,
      initiator: request.securityInitiator
    )
  }

  /// Upgrade Insecure Requests 4.1 step 1: a navigation request says the client prefers
  /// `https`, unless its URL is potentially trustworthy and its host a preloadable HSTS host.
  ///
  /// https://w3c.github.io/webappsec-upgrade-insecure-requests/#upgrade-request
  static func setUpgradeInsecureRequestsHeader(
    _ request: inout Request,
    isPreloadableHSTSHost: Bool
  ) {
    guard
      InsecureRequestsPolicy.sendsHeader(
        navigationTo: request.currentURL,
        isPreloadableHSTSHost: isPreloadableHSTSHost
      )
    else { return }

    request.headerList.set(name: "Upgrade-Insecure-Requests", value: "1")
  }

  /// Step 7's mixed content and Content Security Policy checks: why the request is blocked,
  /// or `nil`. The violations found are reported either way.
  static func securityBlockedReason(_ request: Request) async -> String? {
    guard let client = request.client else { return nil }

    if client.mixedContent.shouldBlockRequest(
      currentURL: request.currentURL,
      destination: request.securityDestination,
      isTopLevelNavigation: request.isTopLevelNavigation
    ) {
      return "mixed content: \(request.currentURL.serialized) is not secure"
    }
    let result = client.cspList.shouldBlock(request.cspRequest)
    await report(result.violations, to: client)
    return result.isBlocked ? "blocked by Content Security Policy" : nil
  }

  /// Step 20's mixed content and Content Security Policy checks on the internal response: why
  /// it is blocked, or `nil`.
  static func securityBlockedReason(_ response: Response, for request: Request) async -> String? {
    guard let client = request.client else { return nil }

    let responseURL = response.unfiltered.url ?? request.currentURL

    if client.mixedContent.shouldBlockResponse(
      responseURL: responseURL,
      destination: request.securityDestination,
      isTopLevelNavigation: request.isTopLevelNavigation
    ) {
      return "mixed content: the response from \(responseURL.serialized) is not secure"
    }
    let result = client.cspList.shouldBlock(responseAt: responseURL, to: request.cspRequest)
    await report(result.violations, to: client)
    return result.isBlocked ? "blocked by Content Security Policy" : nil
  }

  private static func report(_ violations: [CSPViolation], to client: RequestClient) async {
    guard let reporter = client.violationReporter else { return }

    for violation in violations {
      await reporter.report(violation)
    }
  }
}

extension Request {
  /// What Content Security Policy reads from the request.
  var cspRequest: CSPRequest {
    CSPRequest(
      url: url,
      currentURL: currentURL,
      destination: securityDestination,
      initiator: securityInitiator,
      nonce: cryptographicNonceMetadata,
      integrityMetadata: integrityMetadata,
      parserMetadata: parserMetadata,
      redirectCount: redirectCount
    )
  }

  /// The destination as WebSecurity names it; the raw values are the standard's in both.
  var securityDestination: RequestDestination {
    RequestDestination(rawValue: destination.rawValue) ?? .none
  }

  var securityInitiator: RequestInitiator {
    RequestInitiator(rawValue: initiator.rawValue) ?? .none
  }

  /// A navigation of a top-level traversable: mode "navigate" and destination "document" (an
  /// iframe's is "iframe").
  var isTopLevelNavigation: Bool { mode == .navigate && destination == .document }
}
