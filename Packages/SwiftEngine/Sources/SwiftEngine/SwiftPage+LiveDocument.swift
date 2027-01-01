import DisplayList
import Style

/// The shown document's scripts, which can still run while it is shown.
extension SwiftPage {
  /// False in a tab that is not selected, whose timers fire less often (`PageTimers`).
  var isShowing: Bool { visibleViewCount > 0 }

  /// What the page is styled for now: its viewport, or a common window's before its content
  /// view has given one.
  var styleEnvironment: MediaEnvironment {
    MediaEnvironment(
      viewport: viewport?.size ?? Size(width: 800, height: 600), scale: viewport?.scale ?? 1)
  }

  /// The scripts of the document about to be committed take over from the last one's.
  func replaceLiveDocument(with live: LiveDocument?) {
    stopShowingChanges()
    self.live?.stop()
    self.live = live
    guard let live else { return }
    live.environment = styleEnvironment
    live.isShowing = isShowing
    live.taskEnded = { [weak self] in self?.scriptTaskEnded() }
    live.start()
  }
}
