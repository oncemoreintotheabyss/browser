import WebURL

/// Upgrade Insecure Requests: an environment's insecure requests policy and upgrade insecure
/// navigations set, set by an enforced `upgrade-insecure-requests` directive and inherited by
/// nested browsing contexts (section 3).
///
/// https://w3c.github.io/webappsec-upgrade-insecure-requests/#upgrading
public struct InsecureRequestsPolicy: Sendable, Hashable {
  /// A host and port that navigations are upgraded to.
  public struct HostAndPort: Sendable, Hashable {
    public var host: WebURL.Host?
    public var port: UInt16?

    public init(host: WebURL.Host?, port: UInt16?) {
      self.host = host
      self.port = port
    }

    public init(_ url: WebURL) {
      self.init(host: url.host, port: url.port)
    }
  }

  /// "Upgrade" when true, "Do Not Upgrade" when false.
  public var upgradesRequests: Bool
  public var upgradeInsecureNavigations: Set<HostAndPort>

  public init(upgradesRequests: Bool = false, upgradeInsecureNavigations: Set<HostAndPort> = []) {
    self.upgradesRequests = upgradesRequests
    self.upgradeInsecureNavigations = upgradeInsecureNavigations
  }

  /// The policy a document or worker at `url` gets from its CSP list: enforcing
  /// `upgrade-insecure-requests` sets "Upgrade" and adds the URL's host and port; report-only
  /// policies have no effect (section 3.1). `inherited` is the embedding document's policy,
  /// which a nested browsing context's documents keep (section 3.3).
  public init(
    cspList: CSPList, url: WebURL, inherited: InsecureRequestsPolicy = InsecureRequestsPolicy()
  ) {
    self = inherited
    let enforces = cspList.policies.contains { policy in
      policy.disposition == .enforce && policy.contains("upgrade-insecure-requests")
    }
    if enforces {
      upgradesRequests = true
      upgradeInsecureNavigations.insert(HostAndPort(url))
    }
  }

  /// Upgrade request to a potentially trustworthy URL, if appropriate (section 4.1): an `http`
  /// URL becomes `https` when the policy upgrades, except a navigation that is not a form
  /// submission, not in a nested browsing context, and not to a host and port in the upgrade
  /// insecure navigations set. Returns `url` unchanged otherwise.
  ///
  /// https://w3c.github.io/webappsec-upgrade-insecure-requests/#upgrade-request
  public func upgraded(
    _ url: WebURL,
    isNavigation: Bool,
    isFormSubmission: Bool = false,
    targetIsNested: Bool = false
  ) -> WebURL {
    if isNavigation, !isFormSubmission, !targetIsNested,
      !upgradeInsecureNavigations.contains(HostAndPort(url))
    {
      return url
    }
    guard upgradesRequests, url.scheme == "http" else { return url }

    var upgraded = url
    upgraded.attributes.protocol = "https"
    return upgraded
  }

  /// Does a navigation request get the `Upgrade-Insecure-Requests: 1` header (section 4.1 step
  /// 1)? When its URL is not potentially trustworthy, or its host is not a preloadable HSTS
  /// host, which an HSTS preload list answers.
  public static func sendsHeader(
    navigationTo url: WebURL,
    isPreloadableHSTSHost: Bool,
    trustworthiness: Trustworthiness = .standard
  ) -> Bool {
    !trustworthiness.isPotentiallyTrustworthy(url) || !isPreloadableHSTSHost
  }
}
