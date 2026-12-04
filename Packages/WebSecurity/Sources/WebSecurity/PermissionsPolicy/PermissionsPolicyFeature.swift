/// A policy-controlled feature: its token and its default allowlist (Permissions Policy 4.1,
/// 4.8).
///
/// https://w3c.github.io/webappsec-permissions-policy/#features
public struct PermissionsPolicyFeature: Sendable, Hashable {
  /// Where a feature is allowed when no policy says otherwise.
  public enum DefaultAllowlist: String, Sendable, Hashable {
    /// `*`: in every document, and delegated to every child navigable.
    case all = "*"
    /// `'self'`: in top-level documents, and in child navigables same origin with their parent.
    case `self` = "'self'"
  }

  public var name: String
  public var defaultAllowlist: DefaultAllowlist

  public init(_ name: String, _ defaultAllowlist: DefaultAllowlist) {
    self.name = name
    self.defaultAllowlist = defaultAllowlist
  }
}
