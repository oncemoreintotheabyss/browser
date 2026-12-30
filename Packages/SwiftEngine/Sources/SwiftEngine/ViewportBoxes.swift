import DisplayList
import Layout
import StyleOutput

/// Finds the boxes the page itself scrolls: those whose nearest scroll container is the
/// viewport, not a scrolling box around them, and that are not fixed in place.
///
/// https://drafts.csswg.org/css-overflow-3/#nearest-scroll-container
struct ViewportBoxes {
  let fragmentTree: FragmentTree
  let styledTree: StyledTree

  /// The border box, in the page's coordinates, of each element whose style `matches` says yes
  /// to. An element in several pieces has the rectangle around them all; one with no box is
  /// left out.
  func borderBoxes(where matches: (ComputedStyle) -> Bool) -> [StyledNodeID: Rectangle] {
    var found: [StyledNodeID: Rectangle] = [:]
    if let root = fragmentTree.root {
      visit(root, parentOrigin: .zero, matches: matches, found: &found)
    }
    return found
  }

  private func visit(
    _ box: BoxFragment, parentOrigin: Point, matches: (ComputedStyle) -> Bool,
    found: inout [StyledNodeID: Rectangle]
  ) {
    let rectangle = box.borderBox.moved(by: parentOrigin)
    if let node = box.node {
      let style = styledTree.style(of: node)
      guard style.position != .fixed else { return }
      if matches(style) {
        found[node] = found[node].map { $0.union(rectangle) } ?? rectangle
      }
      guard !isScrollContainer(node, style: style) else { return }
    }
    visitBoxes(in: box.children, parentOrigin: rectangle.origin, matches: matches, found: &found)
  }

  private func visitBoxes(
    in fragments: [Fragment], parentOrigin: Point, matches: (ComputedStyle) -> Bool,
    found: inout [StyledNodeID: Rectangle]
  ) {
    for fragment in fragments {
      switch fragment {
      case .box(let box):
        visit(box, parentOrigin: parentOrigin, matches: matches, found: &found)
      case .line(let line):
        visitBoxes(
          in: line.children, parentOrigin: line.rectangle.moved(by: parentOrigin).origin,
          matches: matches, found: &found)
      case .text: break
      }
    }
  }

  /// Whether `node` scrolls its own contents. The root element's `overflow` is the viewport's,
  /// and so is the body's when the root's is `visible`.
  ///
  /// https://drafts.csswg.org/css-overflow-3/#overflow-propagation
  private func isScrollContainer(_ node: StyledNodeID, style: ComputedStyle) -> Bool {
    guard node != styledTree.root else { return false }
    if let root = styledTree.root, styledTree.parent(of: node) == root,
      styledTree.elementName(of: node) == "body", styledTree.style(of: root).isOverflowVisible
    {
      return false
    }
    return [style.overflowX, style.overflowY].contains { $0 != .visible && $0 != .clip }
  }
}

extension ComputedStyle {
  fileprivate var isOverflowVisible: Bool { overflowX == .visible && overflowY == .visible }
}

extension Rectangle {
  fileprivate func moved(by offset: Point) -> Self {
    Self(origin: origin.offset(by: offset), size: size)
  }

  /// The smallest rectangle around this one and `other`.
  fileprivate func union(_ other: Self) -> Self {
    let left = min(origin.x, other.origin.x)
    let top = min(origin.y, other.origin.y)
    let right = max(origin.x + size.width, other.origin.x + other.size.width)
    let bottom = max(origin.y + size.height, other.origin.y + other.size.height)
    return Self(
      origin: Point(x: left, y: top), size: Size(width: right - left, height: bottom - top))
  }
}
