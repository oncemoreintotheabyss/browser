import DisplayList
import StyleOutput

/// Places a list item's outside marker.
///
/// [CSS Lists 3, section 3.5](https://drafts.csswg.org/css-lists-3/#list-style-position-property):
/// an outside marker is "placed outside the principal block box", and
/// section 3.1 asks that it be aligned with the item's first line box.
/// CSS 2 (section 12.5.1) says the same: "The marker box is outside the
/// principal block box." So the marker is laid out as an inline-block would
/// be (its width shrinks to fit its text), its margin box's end edge is put
/// against the start edge of the item's first line box, and its baseline
/// on that line's baseline. It takes no room and changes no line. An item
/// with no line box gets its marker at the top of its content box, at its
/// start.
///
/// The marker's fragment is the item's first child, a `kind: block`
/// fragment for the marker's node with its line inside.
struct OutsideMarker {
  let blockLayout: BlockLayout

  /// Places the outside marker of `item`, if it has one.
  func place(of item: Box, in fragment: inout BoxFragment, containingBlock: ContainingBlock) {
    for marker in item.outsideMarkers {
      place(marker, of: item, in: &fragment, containingBlock: containingBlock)
    }
  }

  /// Lays out `marker`, the outside marker of `item`, whose fragment is
  /// `fragment`, and puts it first among the fragment's children.
  /// `containingBlock` is the item's content box.
  func place(
    _ marker: Box,
    of item: Box,
    in fragment: inout BoxFragment,
    containingBlock: ContainingBlock
  ) {
    var unused = FloatContext()
    let laidOut = blockLayout.layout(marker, in: containingBlock, at: .origin, floats: &unused)
    var markerFragment = laidOut.fragment
    markerFragment.kind = .block
    let ascent = AtomicBaseline(block: laidOut, style: marker.style).ascent
    let outerWidth =
      markerFragment.margin.left + markerFragment.borderBox.size.width
      + markerFragment.margin.right
    let line = target(in: fragment, of: item, markerAscent: ascent)
    let left = item.style.direction == .rightToLeft ? line.right : line.left - outerWidth
    markerFragment.borderBox.origin = Point(
      x: left + markerFragment.margin.left,
      y: line.baseline - ascent + markerFragment.margin.top
    )
    fragment.children.insert(.box(markerFragment), at: 0)
  }

  /// The line a marker goes beside: its left and right edges and its
  /// baseline, relative to the item's border box.
  private struct Target {
    var left: Double
    var right: Double
    var baseline: Double
  }

  /// Where the marker goes: beside the first line box, or, with no line
  /// box, beside the content box with the baseline where the marker's top
  /// is at the content box's top.
  private func target(in fragment: BoxFragment, of item: Box, markerAscent: Double) -> Target {
    let skipped = Self.outOfFlowNodes(in: item)
    if let (origin, line) = Self.firstLine(in: fragment.children, offset: .zero, skipping: skipped)
    {
      return Target(
        left: origin.x, right: origin.x + line.rectangle.size.width,
        baseline: origin.y + line.baseline)
    }
    let left = fragment.border.left + fragment.padding.left
    let top = fragment.border.top + fragment.padding.top
    return Target(
      left: left, right: left + fragment.contentBox.size.width, baseline: top + markerAscent)
  }

  /// The first line box among `children` or in the in-flow blocks among
  /// them, depth first, with its top-left corner relative to the fragment
  /// that holds `children`, which is at `offset`.
  private static func firstLine(
    in children: [Fragment],
    offset: Point,
    skipping skipped: Set<StyledNodeID>
  ) -> (Point, LineFragment)? {
    for child in children {
      switch child {
      case .line(let line):
        let origin = Point(
          x: offset.x + line.rectangle.origin.x, y: offset.y + line.rectangle.origin.y)
        return (origin, line)
      case .box(let box) where box.kind == .block && !box.children.isEmpty:
        if let node = box.node, skipped.contains(node) { continue }
        let origin = Point(
          x: offset.x + box.borderBox.origin.x, y: offset.y + box.borderBox.origin.y)
        if let found = firstLine(in: box.children, offset: origin, skipping: skipped) {
          return found
        }
      case .box, .text:
        continue
      }
    }
    return nil
  }

  /// The floats and absolutely positioned boxes in `box`, whose lines are
  /// not the item's.
  private static func outOfFlowNodes(in box: Box) -> Set<StyledNodeID> {
    var found: Set<StyledNodeID> = []
    for child in box.children {
      if child.isOutOfFlow, let node = child.node {
        found.insert(node)
      } else {
        found.formUnion(outOfFlowNodes(in: child))
      }
    }
    return found
  }
}
