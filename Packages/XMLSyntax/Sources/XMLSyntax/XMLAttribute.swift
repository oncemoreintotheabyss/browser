/// An attribute of a start tag.
public struct XMLAttribute: Equatable, Sendable {
  /// The qualified name, as written.
  public var name: String
  /// The value after attribute-value normalization: references replaced, and each white
  /// space character written literally turned into a space.
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}
