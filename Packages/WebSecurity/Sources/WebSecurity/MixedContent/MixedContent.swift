import WebURL

/// Mixed Content: what an environment's requests may load over insecure connections. Made once
/// per request's client from its origin and its ancestors' origins.
///
/// https://w3c.github.io/webappsec-mixed-content/
public struct MixedContent: Sendable, Hashable {
  /// Whether the client prohibits mixed security contexts (section 4.3).
  public var prohibitsMixedSecurityContexts: Bool
  /// Whether the user has told the browser to allow mixed content here (section 7.2).
  public var userAllowsMixedContent: Bool
  public var trustworthiness: Trustworthiness

  public init(
    prohibitsMixedSecurityContexts: Bool,
    userAllowsMixedContent: Bool = false,
    trustworthiness: Trustworthiness = .standard
  ) {
    self.prohibitsMixedSecurityContexts = prohibitsMixedSecurityContexts
    self.userAllowsMixedContent = userAllowsMixedContent
    self.trustworthiness = trustworthiness
  }

  /// Does the client prohibit mixed security contexts? Yes when its origin, or the origin of
  /// an ancestor navigable's active document (for a window), is potentially trustworthy.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#categorize-settings-object
  public init(
    clientOrigin: WebURL.Origin,
    ancestorOrigins: [WebURL.Origin] = [],
    userAllowsMixedContent: Bool = false,
    trustworthiness: Trustworthiness = .standard
  ) {
    let prohibits = ([clientOrigin] + ancestorOrigins).contains(
      where: trustworthiness.isPotentiallyTrustworthy)
    self.init(
      prohibitsMixedSecurityContexts: prohibits,
      userAllowsMixedContent: userAllowsMixedContent,
      trustworthiness: trustworthiness
    )
  }

  /// Does a worker prohibit mixed security contexts? Yes when its origin is potentially
  /// trustworthy, or when its owner's environment prohibits them: a `data:` worker's origin
  /// is opaque and it has no ancestors, so 4.3 as written would let a worker an `https` page
  /// makes load what the page cannot. HTML answers "is a secure context" for a worker by its
  /// owner the same way.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#categorize-settings-object
  public init(
    workerOrigin: WebURL.Origin,
    ownerProhibitsMixedSecurityContexts: Bool,
    userAllowsMixedContent: Bool = false,
    trustworthiness: Trustworthiness = .standard
  ) {
    self.init(
      prohibitsMixedSecurityContexts: ownerProhibitsMixedSecurityContexts
        || trustworthiness.isPotentiallyTrustworthy(workerOrigin),
      userAllowsMixedContent: userAllowsMixedContent,
      trustworthiness: trustworthiness
    )
  }

  /// Is a request with this destination and initiator upgradeable rather than blockable? An
  /// image (not from `srcset` or `<picture>`), audio, or video.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#category-upgradeable
  public static func isUpgradeable(destination: RequestDestination, initiator: RequestInitiator)
    -> Bool
  {
    switch destination {
    case .audio, .video: true
    case .image: initiator != .imageset
    default: false
    }
  }

  /// Upgrade a mixed content request to a potentially trustworthy URL, if appropriate: an
  /// upgradeable `http` request becomes `https`. Fetch calls this at the top of main fetch,
  /// after the `upgrade-insecure-requests` upgrade. Returns `url` unchanged otherwise.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#upgrade-algorithm
  public func upgraded(
    _ url: WebURL,
    destination: RequestDestination,
    initiator: RequestInitiator
  ) -> WebURL {
    guard !trustworthiness.isPotentiallyTrustworthy(url), !Self.isIPAddress(url.host),
      prohibitsMixedSecurityContexts,
      Self.isUpgradeable(destination: destination, initiator: initiator),
      url.scheme == "http"
    else { return url }

    var upgraded = url
    upgraded.attributes.protocol = "https"
    return upgraded
  }

  /// Should fetching the request, at its current URL, be blocked as mixed content? A top-level
  /// navigation (destination `document` with no parent) never is.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#should-block-fetch
  public func shouldBlockRequest(
    currentURL: WebURL,
    destination: RequestDestination,
    isTopLevelNavigation: Bool
  ) -> Bool {
    isBlocked(currentURL, destination: destination, isTopLevelNavigation: isTopLevelNavigation)
  }

  /// Should the response, at `responseURL`, to the request be blocked as mixed content? An
  /// unauthenticated response is, in a context that prohibits mixed security contexts.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#should-block-response
  public func shouldBlockResponse(
    responseURL: WebURL,
    destination: RequestDestination,
    isTopLevelNavigation: Bool
  ) -> Bool {
    isBlocked(responseURL, destination: destination, isTopLevelNavigation: isTopLevelNavigation)
  }

  /// Should a navigation response or a download be aborted? When the source document's URL is
  /// potentially trustworthy and any URL the response went through is not (section 5.2).
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#html
  public func shouldAbortNavigationOrDownload(sourceDocumentURL: WebURL, responseURLList: [WebURL])
    -> Bool
  {
    trustworthiness.isPotentiallyTrustworthy(sourceDocumentURL)
      && !responseURLList.allSatisfy(trustworthiness.isPotentiallyTrustworthy)
  }

  private func isBlocked(_ url: WebURL, destination: RequestDestination, isTopLevelNavigation: Bool)
    -> Bool
  {
    guard prohibitsMixedSecurityContexts, !userAllowsMixedContent else { return false }
    guard !trustworthiness.isPotentiallyTrustworthy(url) else { return false }

    return !(destination == .document && isTopLevelNavigation)
  }

  private static func isIPAddress(_ host: WebURL.Host?) -> Bool {
    switch host {
    case .ipv4, .ipv6: true
    default: false
    }
  }
}
