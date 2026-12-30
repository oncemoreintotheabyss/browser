import DisplayList

extension SwiftPage {
  /// The content view's size and display scale changed: style, lay out, and
  /// paint the document again for them, at the page's zoom. An empty size, which a view has
  /// before it is laid out, is ignored.
  func viewportDidChange(to size: Size, scale: Double) {
    guard size.width > 0, size.height > 0, scale > 0 else { return }
    viewSize = size
    displayScale = scale
    let changed = Viewport(
      size: Size(width: size.width / zoom, height: size.height / zoom), scale: scale * zoom,
      zoom: zoom, topInset: topInset)
    guard changed != viewport else { return }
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
    guard let document, let target = viewport, !renderer.isRendering,
      !isShown(document, for: target)
    else { return }
    renderer.isRendering = true
    // Counts documents, and late stylesheets too, so a render of what has since changed is
    // dropped.
    let preparationCount = renderer.preparationCount
    Task { [weak self, preparation] in
      let page = await preparation.render(document, for: target)
      guard let self else { return }
      renderer.isRendering = false
      guard renderer.preparationCount == preparationCount else { return renderAgainIfNeeded() }
      let snapped = rendered?.snappedElement(at: scrollPosition)
      show(page, for: target)
      if !snapAgain(to: snapped) { restAtASnapPosition() }
    }
  }

  /// Whether what is on screen is what `document` looks like in `target`.
  /// Only a text file depends on the title bar, so a web page is not
  /// rendered again for it.
  private func isShown(_ document: PreparedDocument, for target: Viewport) -> Bool {
    guard var shown = renderer.shownViewport else { return false }
    if !document.loaded.isTextFile {
      shown.topInset = target.topInset
    }
    return shown == target
  }
}
