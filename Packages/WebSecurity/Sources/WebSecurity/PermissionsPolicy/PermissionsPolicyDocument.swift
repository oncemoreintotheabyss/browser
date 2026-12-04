import WebURL

/// What "is feature enabled in document for origin?" reads from a document: its permissions
/// policy, its report-only permissions policy, and its origin.
public struct PermissionsPolicyDocument: Sendable {
  public var policy: PermissionsPolicy
  public var reportOnlyPolicy: PermissionsPolicy?
  public var origin: WebURL.Origin

  public init(
    policy: PermissionsPolicy, reportOnlyPolicy: PermissionsPolicy? = nil, origin: WebURL.Origin
  ) {
    self.policy = policy
    self.reportOnlyPolicy = reportOnlyPolicy
    self.origin = origin
  }

  /// Is the feature enabled in the document for `origin` (9.10)? With a violation to report
  /// when it is disabled by the policy, or else by the report-only policy; the caller generates
  /// and queues the report (`report` is false for a query that is not an attempt to use it).
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-is-feature-enabled
  public func isFeatureEnabled(
    _ feature: String,
    for origin: WebURL.Origin,
    report: Bool = true
  ) -> (isEnabled: Bool, violation: PermissionsPolicyViolation?) {
    let result = policy.check(feature, origin: origin, documentOrigin: self.origin)
    let reportOnlyResult =
      reportOnlyPolicy?.check(feature, origin: origin, documentOrigin: self.origin) ?? true
    guard report else { return (result, nil) }

    if !result {
      return (
        result,
        PermissionsPolicyViolation(
          feature: feature, disposition: .enforce, endpoint: policy.reportingEndpoint(for: feature))
      )
    }
    if !reportOnlyResult {
      let endpoint = reportOnlyPolicy?.reportingEndpoint(for: feature)
      return (
        result,
        PermissionsPolicyViolation(feature: feature, disposition: .report, endpoint: endpoint)
      )
    }
    return (result, nil)
  }
}

/// A `permissions-policy-violation` report's data: the feature, whether it was enforced or only
/// reported, and the endpoint named by `report-to`, if any (9.13). The caller adds the source
/// position and queues it.
///
/// https://w3c.github.io/webappsec-permissions-policy/#algo-report-permissions-policy-violation
public struct PermissionsPolicyViolation: Sendable, Hashable {
  public enum Disposition: String, Sendable, Hashable {
    case enforce
    case report
  }

  public var feature: String
  public var disposition: Disposition
  public var endpoint: String?

  public init(feature: String, disposition: Disposition, endpoint: String?) {
    self.feature = feature
    self.disposition = disposition
    self.endpoint = endpoint
  }
}
