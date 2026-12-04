import WebURL

/// A declared policy: each feature's allowlist, and where to report each feature's violations
/// (Permissions Policy 4.2).
///
/// https://w3c.github.io/webappsec-permissions-policy/#declared-policy
public struct DeclaredPermissionsPolicy: Sendable {
  public var declarations: [String: PermissionsPolicyAllowlist]
  public var reportingConfiguration: [String: String]

  public init(
    declarations: [String: PermissionsPolicyAllowlist] = [:],
    reportingConfiguration: [String: String] = [:]
  ) {
    self.declarations = declarations
    self.reportingConfiguration = reportingConfiguration
  }

  /// Process response policy (9.1) and construct policy from dictionary and origin (9.2): a
  /// `Permissions-Policy` (or `-Report-Only`) field value, parsed as a structured field
  /// dictionary. A value that does not parse gives an empty policy.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-construct-policy
  public init(
    parsingHeader fieldValue: String, origin: WebURL.Origin, registry: PermissionsPolicyRegistry
  ) {
    self.init()
    guard let dictionary = StructuredField.Dictionary(parsing: fieldValue) else { return }

    for member in dictionary.members {
      guard let feature = registry.feature(named: member.key) else { continue }

      let (items, parameters) = Self.items(of: member.value)
      if case .token(let endpoint) = parameters["report-to"] {
        reportingConfiguration[feature.name] = endpoint
      }
      declarations[feature.name] = Self.allowlist(items, origin: origin)
    }
  }

  /// An item stands for itself; an inner list for its items. A lone string is read as a list
  /// of one, as the structured header serialization allows (5.2).
  private static func items(of member: StructuredField.Member) -> (
    [StructuredField.BareItem], StructuredField.Parameters
  ) {
    switch member {
    case .item(let item): ([item.value], item.parameters)
    case .innerList(let list): (list.items.map(\.value), list.parameters)
    }
  }

  private static func allowlist(_ items: [StructuredField.BareItem], origin: WebURL.Origin)
    -> PermissionsPolicyAllowlist
  {
    if items.contains(.token("*")) { return .all }
    var allowlist = PermissionsPolicyAllowlist()
    for item in items {
      switch item {
      case .token("self"):
        allowlist.selfOrigin = origin
      case .string(let text):
        if let expression = PermissionsPolicyAllowlist.sourceExpression(text) {
          allowlist.expressions.append(expression)
        }
      default:
        break
      }
    }
    return allowlist
  }
}
