import DisplayList
import Layout
import StyleOutput

/// Finds what is under a point of a laid-out page, and how far down the page
/// reaches.
///
/// Points are in the page's coordinates: CSS pixels from the top left of the
/// initial containing block, with nothing scrolled.
struct HitTester: Sendable {
  let fragmentTree: FragmentTree

  /// The styled node of the deepest fragment under `point` that came from a
  /// node, or nil when the point is outside every fragment.
  ///
  /// Later children are tried first, since they are painted later and so on
  /// top: right for fragments in normal flow, an approximation for floats
  /// and positioned boxes, which Paint draws in another order. Children are
  /// searched even outside their parent, since fragments may overflow it.
  /// A line box, or an anonymous box, under the point gives the node of its
  /// nearest ancestor that has one. What comes after a clamp point does not
  /// show, so it is not under any point.
  func node(at point: Point) -> StyledNodeID? {
    guard let root = fragmentTree.root else { return nil }
    return Self.node(at: point, in: .box(root), parentOrigin: .zero)
  }

  /// The lowest bottom edge of any fragment that shows, or of the root's margin box:
  /// the height of the page's content, for scrolling.
  var contentHeight: Double {
    guard let root = fragmentTree.root else { return 0 }
    let rootMarginBottom = root.borderBox.origin.y + root.borderBox.size.height + root.margin.bottom
    return max(rootMarginBottom, Self.lowestEdge(of: .box(root), parentOrigin: .zero))
  }

  /// The highest top edge of any fragment that came from one of `nodes`, or
  /// nil when none of them has a fragment: where an element and what is
  /// inside it start on the page, for scrolling it into view.
  func top(ofAny nodes: Set<StyledNodeID>) -> Double? {
    guard let root = fragmentTree.root else { return nil }
    return Self.top(ofAny: nodes, in: .box(root), parentOrigin: .zero)
  }

  private static func top(
    ofAny nodes: Set<StyledNodeID>,
    in fragment: Fragment,
    parentOrigin: Point
  ) -> Double? {
    let rectangle = absolute(fragment.rectangle, from: parentOrigin)
    let own = fragment.node.flatMap { nodes.contains($0) ? rectangle.origin.y : nil }
    let tops = fragment.children.compactMap { child in
      top(ofAny: nodes, in: child, parentOrigin: rectangle.origin)
    }
    return (tops + [own].compactMap(\.self)).min()
  }

  private static func node(
    at point: Point,
    in fragment: Fragment,
    parentOrigin: Point
  ) -> StyledNodeID? {
    let rectangle = absolute(fragment.rectangle, from: parentOrigin)
    for child in fragment.shownChildren.reversed() {
      if let found = node(at: point, in: child, parentOrigin: rectangle.origin) {
        return found
      }
    }
    return contains(rectangle, point) ? fragment.node : nil
  }

  private static func lowestEdge(of fragment: Fragment, parentOrigin: Point) -> Double {
    let rectangle = absolute(fragment.rectangle, from: parentOrigin)
    return fragment.shownChildren.reduce(rectangle.origin.y + rectangle.size.height) {
      max($0, lowestEdge(of: $1, parentOrigin: rectangle.origin))
    }
  }

  private static func absolute(_ rectangle: Rectangle, from parentOrigin: Point) -> Rectangle {
    let origin = Point(
      x: parentOrigin.x + rectangle.origin.x, y: parentOrigin.y + rectangle.origin.y)
    return Rectangle(origin: origin, size: rectangle.size)
  }

  private static func contains(_ rectangle: Rectangle, _ point: Point) -> Bool {
    point.x >= rectangle.origin.x && point.x < rectangle.origin.x + rectangle.size.width
      && point.y >= rectangle.origin.y && point.y < rectangle.origin.y + rectangle.size.height
  }
}
