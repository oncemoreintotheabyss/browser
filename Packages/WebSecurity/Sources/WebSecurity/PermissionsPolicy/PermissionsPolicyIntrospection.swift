import WebURL

/// What a `PermissionsPolicy` object answers from script (Permissions Policy 7.2): a document's
/// `document.permissionsPolicy`, or an `<iframe>`'s `iframe.permissionsPolicy`. The binding
/// makes one per node and calls these.
///
/// https://w3c.github.io/webappsec-permissions-policy/#the-policy-object
public struct PermissionsPolicyIntrospection: Sendable {
  /// The observable policy of the associated node.
  public let policy: PermissionsPolicy
  /// The document's origin, or the element's declared origin.
  public let defaultOrigin: WebURL.Origin
  private let isElement: Bool

  /// A document's object: its permissions policy, and its origin.
  public init(document: PermissionsPolicyDocument) {
    policy = document.policy
    defaultOrigin = document.origin
    isElement = false
  }

  /// An `<iframe>`'s object. Its observable policy is the policy its navigable would inherit at
  /// the declared origin (`PermissionsPolicyDeclaredOrigin`), with no declarations.
  public init(
    container: PermissionsPolicy.Container,
    declaredOrigin: WebURL.Origin,
    registry: PermissionsPolicyRegistry = .standard
  ) {
    policy = PermissionsPolicy(container: container, origin: declaredOrigin, registry: registry)
    defaultOrigin = declaredOrigin
    isElement = true
  }

  /// `allowsFeature(feature, origin)`, the origin defaulting to the default origin.
  public func allowsFeature(_ feature: String, origin: WebURL.Origin? = nil) -> Bool {
    let origin = origin ?? defaultOrigin
    guard policy.registry.feature(named: feature) != nil else { return false }

    // A frame's observable policy has no declarations, and its default allowlist was applied
    // when it was inherited; a document's falls back to its default allowlist.
    if isElement { return policy.featureValue(feature, for: origin) }
    return policy.check(feature, origin: origin, documentOrigin: defaultOrigin)
  }

  /// `features()`: every supported feature, alphabetized.
  public func features() -> [String] {
    policy.registry.features.keys.sorted()
  }

  /// `allowedFeatures()`: the supported features allowed for the default origin, alphabetized.
  public func allowedFeatures() -> [String] {
    features().filter { allowsFeature($0) }
  }

  /// `getAllowlistForFeature(feature)`: a declared allowlist as `*`, or the serializations of
  /// its self-origin, its src-origin, and its expressions. A feature with no declaration has
  /// its default allowlist, `*` or the default origin, when it is allowed, and is empty
  /// otherwise.
  public func allowlist(for feature: String) -> [String] {
    guard let allowlist = policy.declaredPolicy.declarations[feature] else {
      guard allowsFeature(feature), let supported = policy.registry.feature(named: feature)
      else { return [] }

      switch supported.defaultAllowlist {
      case .all: return ["*"]
      case .self: return [defaultOrigin.serialized]
      }
    }
    if allowlist.isAll { return ["*"] }
    var result: [String] = []
    if let selfOrigin = allowlist.selfOrigin { result.append(selfOrigin.serialized) }
    if let srcOrigin = allowlist.srcOrigin { result.append(srcOrigin.serialized) }
    return result + allowlist.expressions.compactMap(Self.serialized)
  }

  /// A permissions-source-expression as written: a scheme source or a host source.
  static func serialized(_ expression: CSPSourceExpression) -> String? {
    switch expression {
    case .scheme(let scheme):
      return scheme + ":"
    case .host(let source):
      let scheme = source.scheme.map { $0 + "://" } ?? ""
      let port = source.port.map { ":" + $0 } ?? ""
      return scheme + source.host + port + source.path
    default:
      return nil
    }
  }
}
