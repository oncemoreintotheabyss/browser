import DocumentLoader

/// Showing what a script changes once the page is shown.
///
/// Each task that may have run a script ends in `scriptTaskEnded()`. A changed document is
/// prepared and rendered off the main actor, one at a time, and no sooner than
/// `changeInterval` after the one before began: every change made meanwhile is in the next, so
/// a page that never stops changing is shown as often as that and leaves the rest of the main
/// actor's time to the reader.
extension SwiftPage {
  /// 30 times a second. A page is laid out whole for each change, which takes longer than a
  /// frame for all but a small one, so a higher rate would only show fewer changes smoothly.
  static let changeInterval = Duration.milliseconds(33)

  /// Shows the document again if the task changed it.
  func scriptTaskEnded() {
    guard changes == nil, isChanged else { return }
    changes = Task { [weak self] in
      while let self, !Task.isCancelled, isChanged {
        let next = ContinuousClock.now + Self.changeInterval
        await showChanges()
        try? await Task.sleep(until: next)
      }
      guard !Task.isCancelled else { return }
      self?.changes = nil
    }
  }

  /// Whether the scripts have changed the document since it was last prepared.
  private var isChanged: Bool {
    guard let live, let document else { return false }
    return live.mutationCount != document.loaded.tree.dom.mutationCount
  }

  /// Prepares the document as it is now, with what it already has, and shows it. What the
  /// change newly asks for is shown as it lands.
  private func showChanges() async {
    guard let live, let document else { return }
    let changed = live.loaded
    let documentCount = renderer.documentCount
    let stages = await preparation.prepareAgain(changed, from: document)
    let title = await preparation.title(of: changed)
    guard !Task.isCancelled, renderer.documentCount == documentCount else {
      stages.rest?.cancel()
      return
    }
    lateStylesheets?.cancel()
    lateStylesheets = nil
    self.document = stages.first
    renderer.preparationCount += 1
    if self.title != title { self.title = title }
    if let target = viewport {
      let page = await preparation.render(stages.first, for: target)
      guard !Task.isCancelled, renderer.documentCount == documentCount else {
        stages.rest?.cancel()
        return
      }
      showKeepingTheReadersPlace(page, for: target)
    }
    if let rest = stages.rest {
      awaitLateStylesheets(rest)
    } else {
      finishLoadingShownDocument()
    }
  }

  /// Drops the changes of a document that is no longer shown.
  func stopShowingChanges() {
    changes?.cancel()
    changes = nil
  }
}
