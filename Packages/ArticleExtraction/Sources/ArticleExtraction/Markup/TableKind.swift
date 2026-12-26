import DOM
import Infra

/// Tells a table of data from one that only lays out the page.
///
/// The first questions are the heuristics HTML gives for this. The rest, for the tables they
/// leave open, are from the pages looked at.
///
/// https://html.spec.whatwg.org/multipage/tables.html#the-table-element
struct TableKind {
  let isLayout: Bool

  init(of table: NodeID, in dom: DOMTree) {
    if dom.hasRole(in: ["none", "presentation"], table) {
      isLayout = true
      return
    }
    let nodes = Self.nodes(ofTable: table, in: dom)
    let hasDataMarks =
      dom.hasRole(in: ["grid", "table", "treegrid"], table)
      || nodes.contains { node in
        dom.isElement(node, namedOneOf: ["caption", "tfoot", "th", "thead"])
          || ["headers", "scope"].contains { dom.attribute($0, of: node) != nil }
      }
    if hasDataMarks {
      isLayout = false
      return
    }

    let rows = nodes.filter { dom.isElement($0, namedOneOf: ["tr"]) }
    let cells = nodes.filter { dom.isElement($0, namedOneOf: ["td"]) }
    let columns = rows.map { row in
      dom.children(of: row).count { dom.isElement($0, namedOneOf: ["td"]) }
    }
    let holdsParts = cells.contains { cell in
      dom.descendants(of: cell).contains {
        dom.isElement($0, namedOneOf: ["h1", "h2", "h3", "h4", "h5", "h6", "table"])
      }
    }
    isLayout = rows.count < 2 || (columns.max() ?? 0) < 2 || holdsParts
  }

  /// What is in `table`, but not in a table inside it.
  private static func nodes(ofTable table: NodeID, in dom: DOMTree) -> [NodeID] {
    var nodes: [NodeID] = []
    var next = dom.following(table, within: table)
    while let node = next {
      nodes.append(node)
      next =
        dom.isElement(node, namedOneOf: ["table"])
        ? dom.followingSkippingDescendants(node, within: table)
        : dom.following(node, within: table)
    }
    return nodes
  }
}
