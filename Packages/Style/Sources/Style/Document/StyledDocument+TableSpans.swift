import DOM
import Infra
import StyleOutput

extension StyledDocument {
  /// Gives HTML's table cells and columns how many columns and rows their
  /// attributes say they span.
  ///
  /// [HTML Standard, section 4.9.12.1](https://html.spec.whatwg.org/multipage/tables.html#forming-a-table):
  /// for `colspan`, "If parsing that value failed, or returned zero, or if the
  /// attribute is absent, then let colspan be 1, instead", at most 1000; for
  /// `rowspan`, 1 where it is absent or does not parse, at most 65534, and zero
  /// for a cell that grows downward to the end of its row group. A `col` or
  /// `colgroup` element's `span` is read as `colspan` is.
  mutating func markTableSpans(in dom: DOMTree) {
    for element in nodes where dom.namespaceURI(of: element) == .htmlNamespace {
      guard let span = Self.tableSpan(of: element, in: dom), span != .single,
        let styled = styledNode(for: element)
      else { continue }
      tree.setTableSpan(span, of: styled)
    }
  }

  private static func tableSpan(of element: NodeID, in dom: DOMTree) -> TableSpan? {
    switch dom.localName(of: element) {
    case "col", "colgroup":
      return TableSpan(columns: columns("span", of: element, in: dom), rows: 1)
    case "td", "th":
      let rows = integer("rowspan", of: element, in: dom) ?? 1
      return TableSpan(
        columns: columns("colspan", of: element, in: dom), rows: rows == 0 ? nil : min(rows, 65534))
    default:
      return nil
    }
  }

  private static func columns(_ name: String, of element: NodeID, in dom: DOMTree) -> Int {
    min(max(integer(name, of: element, in: dom) ?? 1, 1), 1000)
  }

  private static func integer(_ name: String, of element: NodeID, in dom: DOMTree) -> Int? {
    dom.attribute(localName: name, namespace: nil, of: element).flatMap(NonNegativeInteger.parse)
  }
}
