import DisplayList

extension SwiftPage {
  /// The content view's size and display scale changed: style, lay out, and
  /// paint the document again for them. An empty size, which a view has
  /// before it is laid out, is ignored.
  func viewportDidChange(to size: Size, scale: Double) {
    let changed = Viewport(size: size, scale: scale)
    guard size.width > 0, size.height > 0, scale > 0, changed != viewport else { return }
    viewport = changed
    renderAgainIfNeeded()
  }

  /// Puts a rendering on screen, then renders again if the viewport changed
  /// while it was being made.
  func show(_ page: RenderedPage, for shownViewport: Viewport) {
    rendered = page
    renderer.shownViewport = shownViewport
    renderer.shownCount += 1
    bandImages.show(rendering: renderer.shownCount)
    // A new rendering is painted without the selection.
    selectionPainter.shownHighlight = nil
    paintSelection()
    if let restoring = renderer.deferredScrollRestores {
      renderer.deferredScrollRestores = nil
      scrollShownDocument(restoring: restoring)
    }
    renderAgainIfNeeded()
  }

  /// Renders the current document for the current viewport, unless that is
  /// what is shown or a render is already under way (whose end calls this
  /// again).
  private func renderAgainIfNeeded() {
    guard let document, let target = viewport, renderer.shownViewport != target,
      !renderer.isRendering
    else { return }
    renderer.isRendering = true
    let documentCount = renderer.documentCount
    Task { [weak self, preparation] in
      let page = await preparation.render(document, for: target)
      guard let self else { return }
      renderer.isRendering = false
      guard renderer.documentCount == documentCount else { return renderAgainIfNeeded() }
      show(page, for: target)
    }
  }
}
