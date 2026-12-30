import DOM
import StyleOutput

/// Keeping the reader's place when a page is laid out again.
///
/// https://drafts.csswg.org/css-scroll-anchoring-1/
extension RenderedPage {
  /// What the view is anchored to when it is scrolled to `position`, or nil at the top of the
  /// page or when nothing in view may be an anchor.
  ///
  /// The box that holds `preferred`, the current match of find in page, comes before any other
  /// when it is in view.
  ///
  /// https://drafts.csswg.org/css-scroll-anchoring-1/#anchor-node-selection
  func scrollAnchor(at position: Double, preferring preferred: NodeID? = nil) -> ScrollAnchor? {
    guard position > 0 else { return nil }
    let candidate = preferred.flatMap(scrollAnchorCandidate(holding:))
      .flatMap { scrollAnchors.isInView($0, at: position) ? $0 : nil }
    guard let anchor = candidate ?? scrollAnchors.anchor(at: position) else { return nil }
    // Measured by the element, as `scrollPosition(keeping:)` will, for a pseudo-element's box.
    let node = styledDocument.node(for: anchor)
    return anchorTop(of: node).map { ScrollAnchor(node: node, offset: $0 - position) }
  }

  /// Where to scroll so `anchor`'s element is as far below the view's top as it was; nil when
  /// it has no box here that may be an anchor.
  func scrollPosition(keeping anchor: ScrollAnchor) -> Double? {
    anchorTop(of: anchor.node).map { $0 - anchor.offset }
  }

  private func anchorTop(of node: NodeID) -> Double? {
    styledDocument.styledNode(for: node).flatMap(scrollAnchors.top(of:))
  }

  /// The nearest box around `node`, or its own, that may be an anchor.
  private func scrollAnchorCandidate(holding node: NodeID) -> StyledNodeID? {
    ([node] + text.dom.ancestors(of: node)).lazy
      .compactMap { styledDocument.styledNode(for: $0) }
      .first { scrollAnchors.top(of: $0) != nil }
  }
}
