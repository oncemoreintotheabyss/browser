import DOM

extension Page {
  /// Puts the contents of each table that only lays out the page in its place, cell by cell.
  mutating func unwrapLayoutTables(in article: NodeID) {
    for table in elements(namedOneOf: ["table"], in: article)
    where TableKind(of: table, in: tree.dom).isLayout {
      let inner = elements(
        namedOneOf: ["caption", "col", "colgroup", "tbody", "td", "th", "tr"], in: table)
      for node in inner where nearestTable(around: node) == table {
        if tree.dom.isElement(node, namedOneOf: ["td", "th"]) {
          rename(node, to: "div")
        }
      }
      for node in inner.reversed() where tree.dom.parent(of: node) != nil {
        if nearestTable(around: node) == table { unwrap(node) }
      }
      unwrap(table)
    }
  }

  private func nearestTable(around node: NodeID) -> NodeID? {
    tree.dom.ancestors(of: node).first { tree.dom.isElement($0, namedOneOf: ["table"]) }
  }
}
