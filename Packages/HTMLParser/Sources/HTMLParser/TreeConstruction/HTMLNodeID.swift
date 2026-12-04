/// Names a node that ``HTMLTreeBuilder`` has asked its consumer to create.
///
/// The builder never holds a node. It hands out an identifier with each
/// ``HTMLTreeEvent/createElement(_:_:)`` and ``HTMLTreeEvent/createTemplateContents(_:template:)``
/// event, in increasing order, and refers to the node by that identifier in later events. The
/// consumer keeps the mapping from identifier to its own node.
public struct HTMLNodeID: Hashable, Sendable {
  public var rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  /// The node the parsed nodes go into: the document, or when parsing a fragment the
  /// consumer's fragment root. It exists before the first event and is never created by one.
  public static let document = HTMLNodeID(rawValue: 0)
}
