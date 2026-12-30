import DisplayList
import Layout
import StyleOutput

/// The boxes of a laid-out page that may anchor its scroll position, so that what the reader is
/// looking at stays put when the page is laid out again and what is above it has changed size.
///
/// Made with the page, off the main actor, on a thread with stack enough for a deeply nested
/// page. Choosing an anchor then follows one path down through the boxes.
///
/// https://drafts.csswg.org/css-scroll-anchoring-1/#anchor-node-selection
struct ScrollAnchors: Sendable {
  /// A box that may be an anchor. The boxes inside it come right after it.
  private struct Candidate {
    let node: StyledNodeID
    /// Its scrollable overflow rectangle, in the page's coordinates.
    var area: Area
    /// The index after the last box inside it.
    var end: Int
  }

  /// The edges of a rectangle.
  struct Area: Equatable, Sendable {
    var left: Double
    var top: Double
    var right: Double
    var bottom: Double

    func isWhole(in other: Self) -> Bool {
      left >= other.left && right <= other.right && top >= other.top && bottom <= other.bottom
    }

    func isOutside(_ other: Self) -> Bool {
      right <= other.left || left >= other.right || bottom <= other.top || top >= other.bottom
    }

    mutating func include(_ other: Self) {
      left = min(left, other.left)
      top = min(top, other.top)
      right = max(right, other.right)
      bottom = max(bottom, other.bottom)
    }
  }

  /// In the order of the fragment tree, which is the order of the document, but for an
  /// absolutely positioned box, which is in its containing block.
  private var candidates: [Candidate] = []

  private let viewportWidth: Double
  private let snapport: Snapport

  init(fragmentTree: FragmentTree, styledTree: StyledTree) {
    viewportWidth = fragmentTree.viewport.width
    let height = fragmentTree.viewport.height
    snapport = Snapport(
      root: styledTree.root.map(styledTree.style(of:)) ?? .initial, viewportHeight: height)
    if let root = fragmentTree.root {
      _ = add(root, origin: .zero, styledTree: styledTree)
    }
  }

  /// What is seen of the page scrolled to `position`, less the root element's `scroll-padding`.
  private func view(at position: Double) -> Area {
    Area(
      left: 0, top: position + snapport.top, right: viewportWidth,
      bottom: position + snapport.bottom)
  }

  /// The anchor when the page is scrolled to `position`: the first box wholly in view, looked
  /// for inside each box that is partly in view, or else the innermost of those.
  ///
  /// https://drafts.csswg.org/css-scroll-anchoring-1/#candidate-examination
  func anchor(at position: Double) -> StyledNodeID? {
    let view = view(at: position)
    var partlySeen: StyledNodeID?
    var index = 0
    var end = candidates.count
    while index < end {
      let candidate = candidates[index]
      if candidate.area.isOutside(view) {
        index = candidate.end
      } else if candidate.area.isWhole(in: view) {
        return candidate.node
      } else {
        partlySeen = candidate.node
        end = candidate.end
        index += 1
      }
    }
    return partlySeen
  }

  /// Whether any of `node`'s box is seen when the page is scrolled to `position`.
  func isInView(_ node: StyledNodeID, at position: Double) -> Bool {
    let view = view(at: position)
    return candidates.contains { $0.node == node && !$0.area.isOutside(view) }
  }

  /// The top edge of `node`'s box, or nil when it may not be an anchor.
  func top(of node: StyledNodeID) -> Double? {
    candidates.first { $0.node == node }?.area.top
  }

  /// Adds `fragment` and what is inside it. Its scrollable overflow area, or nil when it does
  /// not scroll with the page.
  private mutating func add(
    _ fragment: BoxFragment, origin: Point, styledTree: StyledTree
  ) -> Area? {
    let own = Self.area(of: fragment.borderBox, from: origin)
    guard let node = fragment.node else { return addContents(of: fragment, own, styledTree) }

    let style = styledTree.style(of: node)
    guard style.position != .fixed else { return nil }
    guard style.overflowAnchor != .none, style.position != .sticky else {
      // Neither it nor what is inside it is an anchor, but it is part of the box it is in.
      return own
    }
    // An inline box that is not atomic is no anchor, but what is inside it may be.
    guard fragment.kind != .inline else { return addContents(of: fragment, own, styledTree) }

    let index = candidates.count
    candidates.append(Candidate(node: node, area: own, end: index + 1))
    let contents = addContents(of: fragment, own, styledTree)
    let clips = style.overflowX != .visible || style.overflowY != .visible
    let area = clips ? own : contents
    candidates[index].area = area
    candidates[index].end = candidates.count
    return area
  }

  /// Adds the boxes in `fragment`. The area around it, `own`, and them.
  private mutating func addContents(
    of fragment: BoxFragment, _ own: Area, _ styledTree: StyledTree
  ) -> Area {
    var area = own
    add(
      fragment.children, origin: Point(x: own.left, y: own.top), styledTree: styledTree,
      around: &area)
    return area
  }

  private mutating func add(
    _ fragments: [Fragment], origin: Point, styledTree: StyledTree, around area: inout Area
  ) {
    for fragment in fragments {
      switch fragment {
      case .box(let box):
        if let contents = add(box, origin: origin, styledTree: styledTree) {
          area.include(contents)
        }
      case .line(let line):
        let lineArea = Self.area(of: line.rectangle, from: origin)
        area.include(lineArea)
        add(
          line.children, origin: Point(x: lineArea.left, y: lineArea.top), styledTree: styledTree,
          around: &area)
      case .text(let text):
        area.include(Self.area(of: text.rectangle, from: origin))
      }
    }
  }

  private static func area(of rectangle: Rectangle, from origin: Point) -> Area {
    let left = origin.x + rectangle.origin.x
    let top = origin.y + rectangle.origin.y
    return Area(
      left: left, top: top, right: left + rectangle.size.width,
      bottom: top + rectangle.size.height)
  }
}
