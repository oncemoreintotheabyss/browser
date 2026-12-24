/// What ``XMLTreeEvent/createElement(_:_:)`` creates: the element's name split as the DOM
/// keeps it, its attributes in the order written, declared defaults included, and where its
/// start tag began.
public struct XMLElementDescription: Equatable, Sendable {
  /// The namespace name, `nil` for none.
  public var namespace: String?
  /// The prefix as written, `nil` for none.
  public var prefix: String?
  public var localName: String
  public var attributes: [XMLTreeAttribute]
  /// Where the start tag's `<` is.
  public var position: XMLSourcePosition

  public init(
    namespace: String?,
    prefix: String?,
    localName: String,
    attributes: [XMLTreeAttribute] = [],
    position: XMLSourcePosition
  ) {
    self.namespace = namespace
    self.prefix = prefix
    self.localName = localName
    self.attributes = attributes
    self.position = position
  }
}
