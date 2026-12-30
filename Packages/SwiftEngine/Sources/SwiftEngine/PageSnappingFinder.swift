import DisplayList
import Layout
import StyleOutput

/// Reads a laid-out page's snapping from its styles: the root element's `scroll-snap-type` and
/// `scroll-padding`, which are the viewport's, and the snap areas of the boxes it scrolls.
///
/// https://drafts.csswg.org/css-scroll-snap-1/
struct PageSnappingFinder {
  let fragmentTree: FragmentTree
  let styledTree: StyledTree
  /// How tall the page is, at least the viewport's height.
  let contentHeight: Double

  /// Nil when the page does not snap along its vertical axis, the only one it scrolls, or has
  /// nothing to snap to.
  var snapping: PageSnapping? {
    guard let root = styledTree.root, let strictness = strictness(of: root) else { return nil }
    let snapport = Snapport(
      root: styledTree.style(of: root), viewportHeight: fragmentTree.viewport.height)
    guard snapport.height > 0 else { return nil }
    let boxes = ViewportBoxes(fragmentTree: fragmentTree, styledTree: styledTree)
      .borderBoxes { $0.scrollSnapAlign.block != .none }
    return PageSnapping(
      isMandatory: strictness == .mandatory,
      positions: boxes.compactMap { snapPosition(of: $0.key, borderBox: $0.value, in: snapport) },
      snapportHeight: snapport.height)
  }

  private func strictness(of root: StyledNodeID) -> ScrollSnapType.Strictness? {
    guard case .snaps(let axis, let strictness) = styledTree.style(of: root).scrollSnapType else {
      return nil
    }
    switch axis {
    case .block, .both, .pair, .vertical: return strictness
    case .horizontal, .inline: return nil
    }
  }

  /// Where the page scrolls to align `node`'s snap area, its border box and its
  /// `scroll-margin`, or as near as the page scrolls. Nil when the area is out of view there.
  private func snapPosition(
    of node: StyledNodeID, borderBox: Rectangle, in snapport: Snapport
  ) -> SnapPosition? {
    let style = styledTree.style(of: node)
    let top = borderBox.origin.y - style.scrollMarginTop
    let bottom = borderBox.origin.y + borderBox.size.height + style.scrollMarginBottom
    let atTop = top - snapport.top
    let atBottom = bottom - snapport.bottom
    let aligned: Double
    switch style.scrollSnapAlign.block {
    case .center: aligned = (atTop + atBottom) / 2
    case .end: aligned = atBottom
    case .none: return nil
    case .start: aligned = atTop
    }
    let scrollable = 0...max(0, contentHeight - fragmentTree.viewport.height)
    let position = min(max(aligned, scrollable.lowerBound), scrollable.upperBound)
    guard position <= atBottom + snapport.height, position >= atTop - snapport.height,
      borderBox.origin.x < fragmentTree.viewport.width,
      borderBox.origin.x + borderBox.size.width > 0
    else { return nil }
    let covered = atTop < atBottom ? atTop...atBottom : nil
    return SnapPosition(
      node: node, position: position,
      covered: covered.flatMap { $0.overlaps(scrollable) ? $0.clamped(to: scrollable) : nil },
      alwaysStops: style.scrollSnapStop == .always)
  }
}
