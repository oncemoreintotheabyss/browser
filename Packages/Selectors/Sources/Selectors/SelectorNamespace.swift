/// The namespace component of a type selector, a universal selector, or an
/// attribute selector: Selectors Level 4, sections 5.3 and 6.4.
///
/// Prefixes are resolved while parsing, so a parsed selector no longer needs
/// the `@namespace` rules of its stylesheet.
public enum SelectorNamespace: Sendable, Hashable {
  /// `*|name`: any namespace, and no namespace. Only produced where it
  /// differs from writing no prefix: on an attribute, or when the stylesheet
  /// declares a default namespace.
  case any

  /// `|name`: no namespace. Also an attribute written without a prefix,
  /// because default namespaces do not apply to attributes.
  case none

  /// `prefix|name`: the namespace that `prefix` was declared for.
  case prefixed(prefix: String, namespace: String)

  /// A type or universal selector written without a prefix: the
  /// stylesheet's default namespace when it declares one, and otherwise any
  /// namespace.
  case unprefixed(defaultNamespace: String?)
}

/// The namespaces a selector may refer to: what the `@namespace` rules of
/// its stylesheet declare.
public struct SelectorNamespaces: Sendable, Hashable {
  /// The default namespace, from `@namespace url(...)` without a prefix.
  public var defaultNamespace: String?

  /// The namespace each declared prefix stands for. Prefixes are
  /// case-sensitive.
  public var prefixes: [String: String]

  public init(defaultNamespace: String? = nil, prefixes: [String: String] = [:]) {
    self.defaultNamespace = defaultNamespace
    self.prefixes = prefixes
  }
}
