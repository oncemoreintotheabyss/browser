extension SwiftPage {
  /// Renders the shown document again each time more of its stylesheets or images land, the
  /// newest when several land during one rendering. The page loads until they all have, and a
  /// new navigation or Stop drops them.
  func awaitLateStylesheets(_ rest: PageArrivals) {
    let documentCount = renderer.documentCount
    lateStylesheets = Task { [weak self] in
      await withTaskCancellationHandler {
        await self?.render(rest, documentCount: documentCount)
      } onCancel: {
        rest.cancel()
      }
      guard let self, isShowing(documentCount) else {
        rest.cancel()
        return
      }
      lateStylesheets = nil
      finishLoading(progress: 1)
    }
  }

  /// Renders each update of `rest` while the document numbered `documentCount` is shown.
  private func render(_ rest: PageArrivals, documentCount: Int) async {
    for await fuller in rest.updates {
      guard isShowing(documentCount) else { return }
      document = fuller
      renderer.preparationCount += 1
      guard let target = viewport else { continue }
      let page = await preparation.render(fuller, for: target)
      guard isShowing(documentCount) else { return }
      showKeepingTheReadersPlace(page, for: target)
    }
  }

  /// Shows `page`, a fuller rendering of the shown document, scrolled so the element at the
  /// top of the view stays where it was, as content above it grows.
  private func showKeepingTheReadersPlace(_ page: RenderedPage, for target: Viewport) {
    let anchor = rendered?.scrollAnchor(at: scrollPosition, viewportWidth: target.size.width)
    let snapped = rendered?.snappedElement(at: scrollPosition)
    show(page, for: target)
    if scrollToStartAgain() || snapAgain(to: snapped) { return }
    if let anchor, let position = page.scrollPosition(keeping: anchor),
      position != scrollPosition
    {
      scroll(to: position)
    }
    restAtASnapPosition()
  }

  /// Whether the document numbered `documentCount` is still shown and still waiting for its
  /// late stylesheets and images.
  private func isShowing(_ documentCount: Int) -> Bool {
    !Task.isCancelled && renderer.documentCount == documentCount
  }

  /// Stop, after the page was shown and before its late stylesheets and images landed: the page
  /// stays as it is, without them.
  func stopLateStylesheets() {
    guard let lateStylesheets else { return }
    lateStylesheets.cancel()
    self.lateStylesheets = nil
    finishLoading(progress: 1)
  }
}
