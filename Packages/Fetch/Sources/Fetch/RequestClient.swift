import WebSecurity

/// What main fetch's security steps read from a request's client (its environment settings
/// object): the policy container's CSP list, the insecure requests policy, the mixed content
/// state made from the client's origin and its ancestors' origins, and where violations go.
/// The document layer makes one per document or worker.
///
/// https://fetch.spec.whatwg.org/#concept-request-client
public struct RequestClient: Sendable {
  /// The policy container's CSP list.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-csp-list
  public var cspList: CSPList

  /// The client's insecure requests policy and upgrade insecure navigations set.
  public var insecureRequestsPolicy: InsecureRequestsPolicy

  /// Whether the client prohibits mixed security contexts, and what the user allows.
  public var mixedContent: MixedContent

  /// Receives the CSP violations main fetch finds; `nil` drops them.
  public var violationReporter: (any CSPViolationReporter)?

  public init(
    cspList: CSPList,
    insecureRequestsPolicy: InsecureRequestsPolicy = InsecureRequestsPolicy(),
    mixedContent: MixedContent,
    violationReporter: (any CSPViolationReporter)? = nil
  ) {
    self.cspList = cspList
    self.insecureRequestsPolicy = insecureRequestsPolicy
    self.mixedContent = mixedContent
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
