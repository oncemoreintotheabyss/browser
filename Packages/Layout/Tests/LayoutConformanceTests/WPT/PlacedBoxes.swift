import DOM
import DisplayList
import Layout
import Style
import StyleOutput

/// Each element's first box, in the document's coordinates, and what
/// `check-layout-th.js` reads of it: `offsetWidth` and `offsetHeight`
/// (the border box), `clientWidth` and `clientHeight` (the padding box;
/// there are no scroll bars), the bounding client rectangle's size, and
/// `offsetLeft` and `offsetTop`.
struct PlacedBoxes {
  private var boxes: [NodeID: (rectangle: Rectangle, border: EdgeSizes)] = [:]
  private let styled: StyledDocument

  init(fragments: FragmentTree, styled: StyledDocument) {
    self.styled = styled
    if let root = fragments.root { record(.box(root), offset: .zero) }
  }

  private mutating func record(_ fragment: Fragment, offset: Point) {
    let rectangle = fragment.rectangle
    let origin = Point(x: offset.x + rectangle.origin.x, y: offset.y + rectangle.origin.y)
    if case .box(let box) = fragment, let node = box.node {
      let element = styled.node(for: node)
      if boxes[element] == nil {
        boxes[element] = (Rectangle(origin: origin, size: rectangle.size), box.border)
      }
    }
    for child in fragment.children {
      record(child, offset: origin)
    }
  }

  /// The value the script compares an attribute with, or nil when the
  /// element has no box or the attribute is not one this runner checks.
  func value(_ attribute: String, of element: NodeID, in dom: DOMTree) -> Double? {
    guard let (rectangle, border) = boxes[element] else { return nil }
    switch attribute {
    case "data-expected-width", "data-expected-bounding-client-rect-width":
      return rectangle.size.width
    case "data-expected-height", "data-expected-bounding-client-rect-height":
      return rectangle.size.height
    case "data-expected-client-width": return rectangle.size.width - border.horizontal
    case "data-expected-client-height": return rectangle.size.height - border.vertical
    case "data-offset-x": return rectangle.origin.x - offsetOrigin(of: element, in: dom).x
    case "data-offset-y": return rectangle.origin.y - offsetOrigin(of: element, in: dom).y
    default: return nil
    }
  }

  /// The origin `offsetLeft` and `offsetTop` are measured from: the
  /// padding edge of the offset parent, the nearest positioned ancestor
  /// (or `td`, `th`, or `table` for a box that is not positioned), or the
  /// document's origin when that is the `body`.
  ///
  /// https://drafts.csswg.org/cssom-view/#dom-htmlelement-offsetparent
  private func offsetOrigin(of element: NodeID, in dom: DOMTree) -> Point {
    let isPositioned = { (node: NodeID) in (styled.style(of: node)?.position ?? .static) != .static
    }
    let ownIsPositioned = isPositioned(element)
    var current = dom.parent(of: element)
    while let ancestor = current, dom.kind(of: ancestor) == .element {
      let name = dom.localName(of: ancestor)
      if name == "body" { return .zero }
      let isTablePart = !ownIsPositioned && ["td", "th", "table"].contains(name ?? "")
      if isPositioned(ancestor) || isTablePart, let (rectangle, border) = boxes[ancestor] {
        return Point(x: rectangle.origin.x + border.left, y: rectangle.origin.y + border.top)
      }
      current = dom.parent(of: ancestor)
    }
    return .zero
  }
}
