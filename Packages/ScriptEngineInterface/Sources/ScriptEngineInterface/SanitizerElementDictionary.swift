/// A `SanitizerElementWithAttributes`: an element's name, and the attributes allowed or
/// removed on it alone, each list there or not. An element a script gave as a string has
/// neither list.
public struct SanitizerElementDictionary: Sendable, Hashable {
  public var name: SanitizerItem
  public var attributes: [SanitizerItem]?
  public var removeAttributes: [SanitizerItem]?

  public init(
    name: SanitizerItem, attributes: [SanitizerItem]? = nil,
    removeAttributes: [SanitizerItem]? = nil
  ) {
    self.name = name
    self.attributes = attributes
    self.removeAttributes = removeAttributes
  }
}
