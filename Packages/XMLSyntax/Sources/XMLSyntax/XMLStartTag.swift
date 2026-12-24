/// A start tag or an empty-element tag.
public struct XMLStartTag: Equatable, Sendable {
  /// The element's qualified name, as written. ``XMLQualifiedName`` splits it.
  public var name: String
  /// The element's namespace name, which ``XMLReader`` resolves from the prefix or the
  /// default namespace: `nil` for none.
  public var namespace: String?
  /// The attributes, in the order written.
  public var attributes: [XMLAttribute]
  /// Whether it is an empty-element tag (`<br/>`), which has no end tag.
  public var isEmpty: Bool

  public init(
    name: String, namespace: String? = nil, attributes: [XMLAttribute] = [],
    isEmpty: Bool = false
  ) {
    self.name = name
    self.namespace = namespace
    self.attributes = attributes
    self.isEmpty = isEmpty
  }
}
