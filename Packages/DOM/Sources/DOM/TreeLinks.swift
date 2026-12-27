/// Reading the tree: parent, children, and siblings.
///
/// https://dom.spec.whatwg.org/#trees
extension DOMTree {
  /// The parent of `node`, or nil when it has none.
  @inlinable
  public func parent(of node: NodeID) -> NodeID? {
    self.node(atLink: row(of: node).parent)
  }

  /// The first child of `node`, or nil when it has no children.
  @inlinable
  public func firstChild(of node: NodeID) -> NodeID? {
    self.node(atLink: row(of: node).firstChild)
  }

  /// The last child of `node`, or nil when it has no children.
  @inlinable
  public func lastChild(of node: NodeID) -> NodeID? {
    self.node(atLink: row(of: node).lastChild)
  }

  /// The sibling just before `node`, or nil when it is a first child or has no
  /// parent.
  @inlinable
  public func previousSibling(of node: NodeID) -> NodeID? {
    self.node(atLink: row(of: node).previousSibling)
  }

  /// The sibling just after `node`, or nil when it is a last child or has no
  /// parent.
  @inlinable
  public func nextSibling(of node: NodeID) -> NodeID? {
    self.node(atLink: row(of: node).nextSibling)
  }

  /// Whether `node` has any children.
  @inlinable
  public func hasChildren(_ node: NodeID) -> Bool {
    row(of: node).firstChild != NodeID.noRow
  }

  /// The children of `node`, in order, as they are right now. The list does not
  /// change when the tree does, so it is safe to mutate the tree while walking
  /// it. To walk children without allocating, follow ``firstChild(of:)`` and
  /// ``nextSibling(of:)``.
  public func children(of node: NodeID) -> [NodeID] {
    var children: [NodeID] = []
    var link = row(of: node).firstChild
    while link != NodeID.noRow {
      children.append(self.node(atRow: link))
      link = rows[Int(link)].nextSibling
    }
    return children
  }

  /// Makes `node`, which must have no parent, a child of `parent` just before
  /// `child`, or the last child when `child` is nil. Checks nothing.
  mutating func link(_ node: NodeID, into parent: NodeID, before child: NodeID?) {
    let nodeRow = Int(node.row)
    let parentRow = Int(parent.row)
    let next = child?.row ?? NodeID.noRow
    let previous = child.map { row(of: $0).previousSibling } ?? rows[parentRow].lastChild
    rows[nodeRow].parent = parent.row
    rows[nodeRow].previousSibling = previous
    rows[nodeRow].nextSibling = next
    if previous == NodeID.noRow {
      rows[parentRow].firstChild = node.row
    } else {
      rows[Int(previous)].nextSibling = node.row
    }
    if next == NodeID.noRow {
      rows[parentRow].lastChild = node.row
    } else {
      rows[Int(next)].previousSibling = node.row
    }
    mutationCount &+= 1
    if recordsChanges {
      changes.append(
        .inserted(
          node,
          parent: parent,
          previousSibling: self.node(atLink: previous),
          nextSibling: child
        )
      )
    }
  }

  /// Takes `node` out of its parent's children. Does nothing when it has no
  /// parent. Checks nothing.
  mutating func unlink(_ node: NodeID) {
    let nodeRow = Int(node.row)
    let row = self.row(of: node)
    guard row.parent != NodeID.noRow else { return }
    if row.previousSibling == NodeID.noRow {
      rows[Int(row.parent)].firstChild = row.nextSibling
    } else {
      rows[Int(row.previousSibling)].nextSibling = row.nextSibling
    }
    if row.nextSibling == NodeID.noRow {
      rows[Int(row.parent)].lastChild = row.previousSibling
    } else {
      rows[Int(row.nextSibling)].previousSibling = row.previousSibling
    }
    rows[nodeRow].parent = NodeID.noRow
    rows[nodeRow].previousSibling = NodeID.noRow
    rows[nodeRow].nextSibling = NodeID.noRow
    mutationCount &+= 1
    if recordsChanges {
      changes.append(
        .removed(
          node,
          oldParent: self.node(atRow: row.parent),
          oldPreviousSibling: self.node(atLink: row.previousSibling),
          oldNextSibling: self.node(atLink: row.nextSibling)
        )
      )
    }
  }
}
