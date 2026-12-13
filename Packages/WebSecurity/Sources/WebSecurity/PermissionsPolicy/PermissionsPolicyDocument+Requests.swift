import WebURL

extension PermissionsPolicyDocument {
  /// Should request be allowed to use feature? (9.15), for Client Hints and the like:
  /// `client` is the document of the request's client when that is a `Window`, and nil when
  /// the request has no client or a worker or worklet one, which may use no feature until the
  /// spec settles them. Otherwise whether the feature is enabled in the document for the
  /// request's origin, with the violation to report, as `isFeatureEnabled(_:for:report:)`.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-should-request-be-allowed-to-use-feature
  public static func shouldRequestBeAllowed(
    toUse feature: String,
    requestOrigin: WebURL.Origin,
    client: PermissionsPolicyDocument?
  ) -> (isAllowed: Bool, violation: PermissionsPolicyViolation?) {
    guard let client else { return (false, nil) }

    let result = client.isFeatureEnabled(feature, for: requestOrigin)
    return (result.isEnabled, result.violation)
  }
}
