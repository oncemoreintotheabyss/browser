extension DOMTree {
  /// Normalizes the descendants of `node`, as `Node.normalize()` does: empty
  /// text nodes are removed, and each run of adjacent text nodes becomes its
  /// first node holding the data of all of them. CDATA sections are left
  /// alone and break a run.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-normalize
  public mutating func normalize(_ node: NodeID) {
    let root = checkedRow(of: node)
    var link = followingLink(root, within: root)
    while link != NodeID.noRow {
      let current = self.node(atRow: link)
      guard rows[Int(link)].kind == .text else {
        link = followingLink(link, within: root)
        continue
      }
      let payload = Int(rows[Int(link)].payload)
      if characterData[payload].isEmpty {
        // A text node has no children, so the node after it in tree order is
        // still the right one once it is gone.
        link = followingLink(link, within: root)
        unlink(current)
        continue
      }
      if let next = nextSibling(of: current), kind(of: next) == .text {
        characterDataChanged(current)
      }
      while let sibling = nextSibling(of: current), kind(of: sibling) == .text {
        characterData[payload] += characterData[Int(row(of: sibling).payload)]
        unlink(sibling)
      }
      link = followingLink(link, within: root)
    }
  }
}
