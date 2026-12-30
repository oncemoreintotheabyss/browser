import DOM
import StyleOutput

extension SwiftPage {
  /// Scrolls the page, laid out again, back to the element it was snapped to before
  /// (`RenderedPage.snappedElement(at:)`). Whether it was snapped to one, and still can be.
  ///
  /// https://drafts.csswg.org/css-scroll-snap-1/#re-snap
  func snapAgain(to element: NodeID?) -> Bool {
    guard let position = element.flatMap({ rendered?.snapPosition(of: $0) }) else { return false }
    if position != scrollPosition { scroll(to: position) }
    return true
  }

  /// Scrolls a page that must rest at a snap position to the nearest, if it is not at one.
  func restAtASnapPosition() {
    let position = scrollPosition
    guard let snapping = rendered?.snapping,
      snapping.rest(from: position, to: position, intent: .absolute) != position
    else { return }
    scroll(to: position)
  }
}

extension RenderedPage {
  /// The element the page is snapped to when it is scrolled to `position`: of those aligned
  /// there, the first in tree order that has no other inside it.
  ///
  /// https://drafts.csswg.org/css-scroll-snap-1/#multiple-aligned-snap-areas
  func snappedElement(at position: Double) -> NodeID? {
    let aligned = snapping?.positions(at: position).map(\.node).sorted() ?? []
    let around = Set(aligned.flatMap(ancestors(of:)))
    return aligned.first { !around.contains($0) }.map(styledDocument.node(for:))
  }

  /// Where the page is scrolled when it is snapped to `element`, or nil when it cannot be.
  func snapPosition(of element: NodeID) -> Double? {
    let styledNode = styledDocument.styledNode(for: element)
    return snapping?.positions.first { $0.node == styledNode }?.position
  }

  private func ancestors(of node: StyledNodeID) -> [StyledNodeID] {
    let tree = styledDocument.tree
    return Array(sequence(first: node) { tree.parent(of: $0) }.dropFirst())
  }
}
