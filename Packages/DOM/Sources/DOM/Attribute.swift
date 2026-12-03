/// One attribute of an element: a name in a namespace, and a value.
///
/// Attributes are values that belong to an element, not nodes in the tree. An
/// element never has two attributes with the same namespace and local name.
///
/// https://dom.spec.whatwg.org/#concept-attribute
public struct Attribute: Hashable, Sendable {
  public var namespace: String?
  public var prefix: String?
  public var localName: String
  public var value: String

  /// Creates an attribute without checking its name, as a parser does.
  public init(
    localName: String,
    value: String,
    namespace: String? = nil,
    prefix: String? = nil
  ) {
    self.namespace = namespace
    self.prefix = prefix
    self.localName = localName
    self.value = value
  }

  /// The local name, preceded by the prefix and a colon when there is a prefix.
  ///
  /// https://dom.spec.whatwg.org/#concept-attribute-qualified-name
  public var qualifiedName: String {
    guard let prefix else { return localName }
    return "\(prefix):\(localName)"
  }
}
