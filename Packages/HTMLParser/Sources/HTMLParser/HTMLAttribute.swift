/// An attribute on a start tag token: a lowercased name and a value with its character
/// references already resolved.
public struct HTMLAttribute: Equatable, Sendable {
  public var name: String
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}
