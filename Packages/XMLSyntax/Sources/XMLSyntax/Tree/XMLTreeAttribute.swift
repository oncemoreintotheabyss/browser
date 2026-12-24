/// An attribute of an element to create, with its name split as the DOM keeps it.
public struct XMLTreeAttribute: Equatable, Sendable {
  /// The namespace name, `nil` for none.
  public var namespace: String?
  /// The prefix as written, `nil` for none.
  public var prefix: String?
  public var localName: String
  public var value: String

  public init(namespace: String?, prefix: String?, localName: String, value: String) {
    self.namespace = namespace
    self.prefix = prefix
    self.localName = localName
    self.value = value
  }
}
