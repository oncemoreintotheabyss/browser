import DOM

extension SwiftPage {
  /// Shows `page`, the shown document laid out again because more of it arrived or the view
  /// changed, scrolled so the reader keeps their place: where the document starts, if they have
  /// not scrolled; the element it was snapped to; or else the element they are looking at, as
  /// what is above it grows or shrinks.
  func showKeepingTheReadersPlace(_ page: RenderedPage, for target: Viewport) {
    let anchor = rendered?.scrollAnchor(at: scrollPosition, preferring: foundNode)
    let snapped = rendered?.snappedElement(at: scrollPosition)
    let isZoomed = renderer.shownViewport.map { $0.zoom != target.zoom } ?? false
    let requestCount = scrollRequestCount
    show(page, for: target)
    if !scrollToStartAgain(), !snapAgain(to: snapped) {
      scroll(keeping: anchor, in: page)
      restAtASnapPosition()
    }
    // The view scrolls in its own units, so the same place on the page is elsewhere in it.
    if isZoomed, scrollRequestCount == requestCount { scroll(to: scrollPosition) }
  }

  private func scroll(keeping anchor: ScrollAnchor?, in page: RenderedPage) {
    guard let anchor, let position = page.scrollPosition(keeping: anchor),
      position != scrollPosition
    else { return }
    scroll(to: position)
  }

  /// The node the current match of find in page starts in, while it is what is selected.
  private var foundNode: NodeID? {
    findSelection == selection ? findSelection?.anchor.node : nil
  }
}
