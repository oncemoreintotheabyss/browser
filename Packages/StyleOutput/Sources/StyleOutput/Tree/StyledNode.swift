/// What a node of a ``StyledTree`` is.
public enum StyledNodeKind: Sendable, Hashable {
  /// An element or a pseudo-element: it has a computed style and may have
  /// children.
  case element

  /// A run of text: it has text, no children, and the style of its parent.
  case text
}

/// One row of a ``StyledTree``'s storage.
struct StyledNode: Sendable, Hashable {
  /// What the node holds, by kind.
  enum Content: Sendable, Hashable {
    case element(ComputedStyle)
    case text(String)
  }

  var content: Content
  var origin: StyledNodeOrigin
  var elementName: String?
  var replacedContent: ReplacedContent?
  var tableSpan: TableSpan?
  var parent: StyledNodeID?
  var firstChild: StyledNodeID?
  var lastChild: StyledNodeID?
  var nextSibling: StyledNodeID?
}
