import WebURL

/// The policies that apply to a document or worker, and the origin `'self'` stands for.
///
/// https://w3c.github.io/webappsec-csp/#csp-list
public struct CSPList: Sendable {
  public var policies: [ContentSecurityPolicy]
  public var selfOrigin: WebURL.Origin

  public init(policies: [ContentSecurityPolicy] = [], selfOrigin: WebURL.Origin) {
    self.policies = policies
    self.selfOrigin = selfOrigin
  }

  /// Parses a response's Content Security Policies (section 2.2.2) from the values of its
  /// `Content-Security-Policy` and `Content-Security-Policy-Report-Only` fields, one entry per
  /// field line. `'self'` is the origin of `responseURL`.
  ///
  /// https://w3c.github.io/webappsec-csp/#parse-response-csp
  public init(
    contentSecurityPolicy: [String],
    contentSecurityPolicyReportOnly: [String],
    responseURL: WebURL
  ) {
    let enforced = ContentSecurityPolicy.policies(
      parsingHeaderValues: contentSecurityPolicy,
      disposition: .enforce
    )
    let reported = ContentSecurityPolicy.policies(
      parsingHeaderValues: contentSecurityPolicyReportOnly,
      disposition: .report
    )
    self.init(policies: enforced + reported, selfOrigin: responseURL.origin)
  }

  /// Whether a policy came from a header rather than a `<meta>`.
  ///
  /// https://w3c.github.io/webappsec-csp/#contains-a-header-delivered-content-security-policy
  public var containsHeaderDeliveredPolicy: Bool {
    policies.contains { $0.source == .header }
  }
}
