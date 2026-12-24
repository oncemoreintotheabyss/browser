/// Names a node that ``XMLTreeBuilder`` has asked its consumer to create, as `HTMLNodeID`
/// does for HTMLParser.
///
/// The builder never holds a node. It hands out an identifier with each
/// ``XMLTreeEvent/createElement(_:_:)``, in increasing order, and refers to the element by it
/// in later events. The consumer keeps the mapping from identifier to its own node.
public struct XMLNodeID: Hashable, Sendable {
  public var rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  /// The document. It exists before the first event and is never created by one.
  public static let document = XMLNodeID(rawValue: 0)
}
