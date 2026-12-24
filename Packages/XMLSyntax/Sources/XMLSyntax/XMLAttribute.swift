/// An attribute of a start tag.
public struct XMLAttribute: Equatable, Sendable {
  /// The qualified name, as written. ``XMLQualifiedName`` splits it.
  public var name: String
  /// The attribute's namespace name, which ``XMLReader`` resolves from the prefix: `nil` for
  /// an attribute without one, and the XMLNS namespace for a namespace declaration.
  public var namespace: String?
  /// The value after attribute-value normalization: references replaced, and each white
  /// space character written literally turned into a space.
  public var value: String

  public init(name: String, namespace: String? = nil, value: String) {
    self.name = name
    self.namespace = namespace
    self.value = value
  }
}
