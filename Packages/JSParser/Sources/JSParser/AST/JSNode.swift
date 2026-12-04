/// One node of the syntax tree: what it is, and where it came from.
public struct JSNode: Sendable, Hashable {
  /// What the node is, with its children.
  public var kind: JSNodeKind

  /// The source text the node covers.
  public var range: JSSourceRange

  /// Creates a node.
  public init(kind: JSNodeKind, range: JSSourceRange) {
    self.kind = kind
    self.range = range
  }
}
