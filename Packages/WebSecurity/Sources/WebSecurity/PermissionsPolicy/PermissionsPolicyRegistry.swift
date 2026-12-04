/// The user agent's supported features, by token. The browser passes its own registry; the
/// standard one holds only features whose default allowlist is written down where this package
/// could check it.
///
/// https://w3c.github.io/webappsec-permissions-policy/#supported-features
public struct PermissionsPolicyRegistry: Sendable, Hashable {
  public let features: [String: PermissionsPolicyFeature]

  public init(_ features: [PermissionsPolicyFeature]) {
    self.features = Dictionary(features.map { ($0.name, $0) }) { first, _ in first }
  }

  public func feature(named name: String) -> PermissionsPolicyFeature? {
    features[name]
  }

  /// One entry per line, alphabetized. Where each default allowlist is defined: `autoplay`,
  /// `cross-origin-isolated`, and `focus-without-user-activation` in HTML's "Policy-controlled
  /// features"; `fullscreen` in the Fullscreen API's "Permissions Policy Integration";
  /// `bluetooth`, `payment`, and `picture-in-picture` as web-platform-tests'
  /// `*-default-permissions-policy.https.sub.html` test them.
  public static let standard = PermissionsPolicyRegistry([
    PermissionsPolicyFeature("autoplay", .self),
    PermissionsPolicyFeature("bluetooth", .self),
    PermissionsPolicyFeature("cross-origin-isolated", .self),
    PermissionsPolicyFeature("focus-without-user-activation", .self),
    PermissionsPolicyFeature("fullscreen", .self),
    PermissionsPolicyFeature("payment", .self),
    PermissionsPolicyFeature("picture-in-picture", .all),
  ])
}
