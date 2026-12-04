import WebURL

/// A document's permissions policy: the inherited policy, "Enabled" or "Disabled" for each
/// supported feature, and the declared policy (Permissions Policy 4.2, 4.3).
///
/// https://w3c.github.io/webappsec-permissions-policy/#policies
public struct PermissionsPolicy: Sendable {
  /// What a child navigable's new document inherits from: its container's node document's
  /// policies and origin, and the container policy its attributes give.
  public struct Container: Sendable {
    public var documentPolicy: PermissionsPolicy
    public var documentReportOnlyPolicy: PermissionsPolicy?
    public var documentOrigin: WebURL.Origin
    public var containerPolicy: [String: PermissionsPolicyAllowlist]

    public init(
      documentPolicy: PermissionsPolicy,
      documentReportOnlyPolicy: PermissionsPolicy? = nil,
      documentOrigin: WebURL.Origin,
      containerPolicy: [String: PermissionsPolicyAllowlist] = [:]
    ) {
      self.documentPolicy = documentPolicy
      self.documentReportOnlyPolicy = documentReportOnlyPolicy
      self.documentOrigin = documentOrigin
      self.containerPolicy = containerPolicy
    }
  }

  /// "Enabled" (true) or "Disabled" (false) for each supported feature.
  public var inheritedPolicy: [String: Bool]
  public var declaredPolicy: DeclaredPermissionsPolicy
  public let registry: PermissionsPolicyRegistry

  /// Create a Permissions Policy for a navigable (9.5): each supported feature's inherited
  /// value from the container, or "Enabled" in a top-level traversable (no container), and no
  /// declarations. `isReportOnly` inherits from the container document's report-only policy.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-create-for-navigable
  public init(
    container: Container?,
    origin: WebURL.Origin,
    isReportOnly: Bool = false,
    registry: PermissionsPolicyRegistry = .standard
  ) {
    self.registry = registry
    declaredPolicy = DeclaredPermissionsPolicy()
    inheritedPolicy = [:]
    for feature in registry.features.values {
      inheritedPolicy[feature.name] = Self.inheritedValue(
        feature,
        container: container,
        origin: origin,
        isReportOnly: isReportOnly
      )
    }
  }

  /// Create a Permissions Policy for a navigable from response (9.6): as above, then the
  /// declarations of the `Permissions-Policy` (or, for `isReportOnly`,
  /// `Permissions-Policy-Report-Only`) field value for every feature the inherited policy
  /// enables. A missing field is nil.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-create-from-response
  public init(
    container: Container?,
    origin: WebURL.Origin,
    header fieldValue: String?,
    isReportOnly: Bool = false,
    registry: PermissionsPolicyRegistry = .standard
  ) {
    self.init(container: container, origin: origin, isReportOnly: isReportOnly, registry: registry)
    guard let fieldValue else { return }

    let declared = DeclaredPermissionsPolicy(
      parsingHeader: fieldValue, origin: origin, registry: registry)
    for (feature, allowlist) in declared.declarations where inheritedPolicy[feature] == true {
      declaredPolicy.declarations[feature] = allowlist
    }
    declaredPolicy.reportingConfiguration = declared.reportingConfiguration
  }

  /// Define an inherited policy for feature in container at origin (9.7).
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-define-inherited-policy-in-container
  static func inheritedValue(
    _ feature: PermissionsPolicyFeature,
    container: Container?,
    origin: WebURL.Origin,
    isReportOnly: Bool
  ) -> Bool {
    guard let container else { return true }

    let parentPolicy = isReportOnly ? container.documentReportOnlyPolicy : container.documentPolicy
    if let parentPolicy {
      guard parentPolicy.featureValue(feature.name, for: container.documentOrigin),
        parentPolicy.featureValue(feature.name, for: origin)
      else { return false }
    }
    if let allowlist = container.containerPolicy[feature.name] {
      return allowlist.matches(origin)
    }
    switch feature.defaultAllowlist {
    case .all: return true
    case .self: return Origins.isSameOrigin(origin, container.documentOrigin)
    }
  }

  /// Get feature value for origin (9.8): disabled when the inherited policy disables it, or a
  /// declaration does not match `origin`.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-get-feature-value-for-origin
  func featureValue(_ feature: String, for origin: WebURL.Origin) -> Bool {
    guard inheritedPolicy[feature] != false else { return false }
    guard let allowlist = declaredPolicy.declarations[feature] else { return true }

    return allowlist.matches(origin)
  }

  /// Check permissions policy (9.9): like the feature value, but a feature without a
  /// declaration falls back to its default allowlist against the document's origin. An
  /// unsupported feature is disabled.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-check-permissions-policy
  public func check(_ feature: String, origin: WebURL.Origin, documentOrigin: WebURL.Origin) -> Bool
  {
    guard let supported = registry.feature(named: feature), inheritedPolicy[feature] != false else {
      return false
    }

    if let allowlist = declaredPolicy.declarations[feature] {
      return allowlist.matches(origin)
    }
    switch supported.defaultAllowlist {
    case .all: return true
    case .self: return Origins.isSameOrigin(origin, documentOrigin)
    }
  }

  /// Get the reporting endpoint for a feature (9.11).
  public func reportingEndpoint(for feature: String) -> String? {
    declaredPolicy.reportingConfiguration[feature]
  }
}
