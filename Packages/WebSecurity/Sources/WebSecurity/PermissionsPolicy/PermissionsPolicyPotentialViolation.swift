import WebURL

/// A `potential-permissions-policy-violation` report's data (Permissions Policy 9.14): a
/// feature a container's attributes leave disabled in its frame, whether that is enforced or
/// only reported, the endpoint named by `report-to`, if any, and the container's `allow` and
/// `src` attributes. The caller adds the source position and queues it.
///
/// https://w3c.github.io/webappsec-permissions-policy/#algo-report-potential-permissions-policy-violation
public struct PermissionsPolicyPotentialViolation: Sendable, Hashable {
  public var feature: String
  public var disposition: PermissionsPolicyViolation.Disposition
  public var endpoint: String?
  public var allowAttribute: String?
  public var srcAttribute: String?

  public init(
    feature: String,
    disposition: PermissionsPolicyViolation.Disposition,
    endpoint: String?,
    allowAttribute: String?,
    srcAttribute: String?
  ) {
    self.feature = feature
    self.disposition = disposition
    self.endpoint = endpoint
    self.allowAttribute = allowAttribute
    self.srcAttribute = srcAttribute
  }
}

extension PermissionsPolicy.Container {
  /// Check potential violation of permissions policy in container (9.12): for each supported
  /// feature, alphabetized, a report when the frame at the declared origin would inherit it
  /// disabled, enforced, or else when only the report-only policy disables it.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-check-potential-violation-in-container
  public func potentialViolations(
    declaredOrigin: WebURL.Origin,
    allowAttribute: String?,
    srcAttribute: String?,
    registry: PermissionsPolicyRegistry = .standard
  ) -> [PermissionsPolicyPotentialViolation] {
    registry.features.keys.sorted().compactMap { name in
      guard let feature = registry.feature(named: name) else { return nil }

      let disposition: PermissionsPolicyViolation.Disposition
      let endpoint: String?
      if !PermissionsPolicy.inheritedValue(
        feature, container: self, origin: declaredOrigin, isReportOnly: false)
      {
        disposition = .enforce
        endpoint = documentPolicy.reportingEndpoint(for: name)
      } else if !PermissionsPolicy.inheritedValue(
        feature, container: self, origin: declaredOrigin, isReportOnly: true)
      {
        disposition = .report
        endpoint = documentReportOnlyPolicy?.reportingEndpoint(for: name)
      } else {
        return nil
      }
      return PermissionsPolicyPotentialViolation(
        feature: name,
        disposition: disposition,
        endpoint: endpoint,
        allowAttribute: allowAttribute,
        srcAttribute: srcAttribute
      )
    }
  }
}
