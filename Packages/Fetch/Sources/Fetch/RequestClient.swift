import WebSecurity
import WebURL

/// What fetch reads from a request's client (its environment settings object): its creation
/// URL and origin, the policy container's referrer policy and CSP list, the insecure requests
/// policy, the mixed content state made from the client's origin and its ancestors' origins,
/// and where violations go. The document layer makes one per document or worker.
///
/// https://fetch.spec.whatwg.org/#concept-request-client
public struct RequestClient: Sendable {
  /// The client's URL, which a referrer "client" becomes: a document's URL (its creation URL
  /// for a worker).
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-environment-creation-url
  public var creationURL: WebURL

  /// The origin a request's origin "client" becomes.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-settings-object-origin
  public var origin: WebURL.Origin

  /// The origin of the top-level document the client is in: its own origin for a top-level
  /// document. Connections are partitioned by its site.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-environment-top-level-origin
  public var topLevelOrigin: WebURL.Origin

  /// Whether the client is in a frame with an ancestor not same-site with the top-level
  /// origin; then its site for cookies is opaque and every request it makes is cross-site.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#concept-document-has-cross-site-ancestor
  public var hasCrossSiteAncestor = false

  /// Whether the client is a document's (a `Window`), rather than a worker's.
  public var isWindow = true

  /// For an `iframe srcdoc` document, the URL of its nearest ancestor document that is not
  /// one, which its requests' referrer "client" becomes in place of `about:srcdoc`.
  public var srcdocAncestorURL: WebURL?

  /// HTML's "site for cookies": the top-level origin, or an opaque origin when an ancestor is
  /// cross-site.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-settings-object-site-for-cookies
  public var siteForCookies: WebURL.Origin { hasCrossSiteAncestor ? .opaque : topLevelOrigin }

  /// The policy container's referrer policy, which main fetch uses when a request has none.
  /// Empty is the default policy.
  public var referrerPolicy: ReferrerPolicy

  /// The policy container's CSP list.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-csp-list
  public var cspList: CSPList

  /// The client's insecure requests policy and upgrade insecure navigations set.
  public var insecureRequestsPolicy: InsecureRequestsPolicy

  /// Whether the client prohibits mixed security contexts, and what the user allows.
  public var mixedContent: MixedContent

  /// The policy container's embedder policy value, which the cross-origin resource policy
  /// check reads.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-embedder-policy
  public var embedderPolicy = EmbedderPolicyValue.unsafeNone

  /// Receives the CSP violations main fetch finds; `nil` drops them.
  public var violationReporter: (any CSPViolationReporter)?

  /// A client at `creationURL`. Its origin defaults to the URL's, its top-level origin to its
  /// origin, its CSP list to none, and its mixed content state to that of a top-level client of
  /// its origin.
  public init(
    creationURL: WebURL,
    origin: WebURL.Origin? = nil,
    topLevelOrigin: WebURL.Origin? = nil,
    referrerPolicy: ReferrerPolicy = .none,
    cspList: CSPList? = nil,
    insecureRequestsPolicy: InsecureRequestsPolicy = InsecureRequestsPolicy(),
    mixedContent: MixedContent? = nil,
    violationReporter: (any CSPViolationReporter)? = nil
  ) {
    let origin = origin ?? creationURL.origin
    self.creationURL = creationURL
    self.origin = origin
    self.topLevelOrigin = topLevelOrigin ?? origin
    self.referrerPolicy = referrerPolicy
    self.cspList = cspList ?? CSPList(selfOrigin: origin)
    self.insecureRequestsPolicy = insecureRequestsPolicy
    self.mixedContent = mixedContent ?? MixedContent(clientOrigin: origin)
    self.violationReporter = violationReporter
  }
}

/// Where main fetch sends a client's Content Security Policy violations: the client's global
/// object fills in its own fields, fires `securitypolicyviolation`, and queues the reports.
///
/// https://w3c.github.io/webappsec-csp/#report-violation
public protocol CSPViolationReporter: Sendable {
  func report(_ violation: CSPViolation) async
}
