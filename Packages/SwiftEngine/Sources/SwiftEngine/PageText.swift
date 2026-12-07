import DOM
import DisplayList
import Layout
import Style
import StyleOutput

/// The text of a rendered page as a selection sees it: the DOM that a
/// selection names places in, the styled tree and the layout that show
/// them, and the way between the two.
struct PageText: Sendable {
  let dom: DOMTree
  let styledDocument: StyledDocument
  let index: TextLayoutIndex

  init(dom: DOMTree, styledDocument: StyledDocument, fragmentTree: FragmentTree) {
    self.dom = dom
    self.styledDocument = styledDocument
    // Generated content (a marker, `::before`) has the originating
    // element as its DOM node, and is not selectable.
    index = TextLayoutIndex(fragmentTree: fragmentTree) { node in
      dom.kind(of: styledDocument.node(for: node)) == .text
    }
  }

  /// The text position nearest `point`, in the page's coordinates.
  func position(at point: Point) -> TextPosition? {
    TextHitTester(index: index).position(at: point)
  }

  /// The DOM's name for a text position.
  func boundaryPoint(for position: TextPosition) -> BoundaryPoint {
    BoundaryPoint(node: styledDocument.node(for: position.node), offset: position.offset)
  }

  /// The text of a styled text node: its DOM node's data.
  func text(of node: StyledNodeID) -> String {
    styledDocument.tree.text(of: node) ?? ""
  }

  /// Which code units of which styled text nodes `selection` holds, for
  /// Paint to highlight.
  func highlightRanges(for selection: Selection) -> [StyledNodeID: Range<Int>] {
    guard let range = selection.range(in: dom), !range.isCollapsed else { return [:] }
    var ranges: [StyledNodeID: Range<Int>] = [:]
    for part in dom.textParts(in: range) where !part.range.isEmpty {
      guard let node = styledDocument.styledNode(for: part.node) else { continue }
      ranges[node] = part.range
    }
    return ranges
  }

  /// A selection of all of the document's text: every child of its body,
  /// or of its root element when it has no body.
  func selectAll() -> Selection? {
    guard let styledRoot = styledDocument.tree.root else { return nil }
    let root = styledDocument.node(for: styledRoot)
    let body = dom.children(of: root).first { dom.localName(of: $0) == "body" }
    return Selection.allChildren(of: body ?? root, in: dom)
  }
}
