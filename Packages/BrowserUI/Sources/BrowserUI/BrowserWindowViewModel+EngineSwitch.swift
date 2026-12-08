import EngineInterface

/// Switching the selected tab from one engine to the next, a developer's
/// shortcut for comparing how two engines show the same page.
extension BrowserWindowViewModel {
  /// The engine after the selected tab's in ``engines``, the first after the
  /// last, or `nil` when there is no tab or no other engine.
  var nextEngine: (any Engine)? {
    guard let selectedTab, engines.count > 1 else { return nil }

    let index = engines.firstIndex { $0.identifier == selectedTab.engine.identifier }
    let nextIndex = index.map { ($0 + 1) % engines.count } ?? 0
    return engines[nextIndex]
  }

  /// Renders the selected tab with ``nextEngine``, loading the address it
  /// was showing.
  func switchToNextEngine() {
    guard let nextEngine else { return }

    selectedTab?.switchEngine(to: nextEngine)
  }
}
