/// A start tag or an empty-element tag.
public struct XMLStartTag: Equatable, Sendable {
  /// The element's qualified name, as written.
  public var name: String
  /// The attributes, in the order written.
  public var attributes: [XMLAttribute]
  /// Whether it is an empty-element tag (`<br/>`), which has no end tag.
  public var isEmpty: Bool

  public init(name: String, attributes: [XMLAttribute] = [], isEmpty: Bool = false) {
    self.name = name
    self.attributes = attributes
    self.isEmpty = isEmpty
  }
}
