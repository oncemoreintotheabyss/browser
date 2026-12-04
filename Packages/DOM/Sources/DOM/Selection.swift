/// What the user has selected in a document, as the Selection API models
/// it: an anchor, where the selection started, and a focus, where it ends
/// and moves to when it is extended. Either may come first in the tree.
///
/// A value, like the rest of this package's API: it does not follow
/// changes to the tree. Read it against the tree it was made in.
///
/// https://w3c.github.io/selection-api/#definition
public struct Selection: Sendable, Hashable {
  public var anchor: BoundaryPoint
  public var focus: BoundaryPoint

  public init(anchor: BoundaryPoint, focus: BoundaryPoint) {
    self.anchor = anchor
    self.focus = focus
  }

  /// A selection with nothing in it, its anchor and focus at `point`.
  public init(collapsedAt point: BoundaryPoint) {
    self.init(anchor: point, focus: point)
  }

  /// Whether the anchor is the focus.
  ///
  /// https://w3c.github.io/selection-api/#dom-selection-iscollapsed
  public var isCollapsed: Bool { anchor == focus }

  /// Moves the focus to `point` and keeps the anchor, as `extend()` does.
  ///
  /// https://w3c.github.io/selection-api/#dom-selection-extend
  public mutating func extend(to point: BoundaryPoint) {
    focus = point
  }

  /// The selection's range: from whichever of the anchor and focus comes
  /// first to the other. Nil when they are not in the same tree.
  ///
  /// https://w3c.github.io/selection-api/#dfn-range
  public func range(in tree: DOMTree) -> StaticRange? {
    switch tree.position(of: anchor, relativeTo: focus) {
    case nil: nil
    case .after: StaticRange(start: focus, end: anchor)
    case .before, .equal: StaticRange(start: anchor, end: focus)
    }
  }

  /// Which way the selection was made: backwards when the focus comes
  /// before the anchor, none when it is collapsed.
  ///
  /// https://w3c.github.io/selection-api/#dfn-direction
  public func direction(in tree: DOMTree) -> SelectionDirection {
    switch tree.position(of: anchor, relativeTo: focus) {
    case .after: .backwards
    case .before: .forwards
    case .equal, nil: .none
    }
  }

  /// A selection of every child of `node`, as `selectAllChildren()` makes
  /// it: from before the first to after the last.
  ///
  /// https://w3c.github.io/selection-api/#dom-selection-selectallchildren
  public static func allChildren(of node: NodeID, in tree: DOMTree) -> Selection {
    Selection(
      anchor: BoundaryPoint(node: node, offset: 0),
      focus: BoundaryPoint(node: node, offset: tree.children(of: node).count)
    )
  }
}

/// Which way a selection was made.
///
/// https://w3c.github.io/selection-api/#dfn-direction
public enum SelectionDirection: Sendable, Hashable {
  case forwards
  case backwards
  case none
}
