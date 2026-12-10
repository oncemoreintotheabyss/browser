extension SwiftPage {
  /// Waits for the shown document's stylesheets and images that missed the time limit, then
  /// renders it again with them. The page loads until they land, and a new navigation or Stop
  /// drops them.
  func awaitLateStylesheets(_ rest: Task<PreparedDocument, Never>) {
    let documentCount = renderer.documentCount
    lateStylesheets = Task { [weak self] in
      let whole = await withTaskCancellationHandler {
        await rest.value
      } onCancel: {
        rest.cancel()
      }
      guard let self, isShowing(documentCount) else { return }
      document = whole
      renderer.preparationCount += 1
      if let target = viewport {
        let page = await preparation.render(whole, for: target)
        guard isShowing(documentCount) else { return }
        show(page, for: target)
      }
      lateStylesheets = nil
      finishLoading(progress: 1)
    }
  }

  /// Whether the document numbered `documentCount` is still shown and still waiting for its
  /// late stylesheets.
  private func isShowing(_ documentCount: Int) -> Bool {
    !Task.isCancelled && renderer.documentCount == documentCount
  }

  /// Stop, after the page was shown and before its late stylesheets landed: the page stays as
  /// it is, without them.
  func stopLateStylesheets() {
    guard let lateStylesheets else { return }
    lateStylesheets.cancel()
    self.lateStylesheets = nil
    finishLoading(progress: 1)
  }
}
