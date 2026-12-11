import EngineInterface
import Foundation

/// The address a load was asked for, shown at once rather than when the new
/// page arrives, and the address bar giving up the focus once one is
/// submitted.
extension BrowserTabViewModel {
  /// What the watcher reads of the page.
  private struct LoadState: Equatable, Sendable {
    var url: URL?
    var isLoading: Bool
    var hasFailed: Bool
  }

  /// Shows `url` in the address bar until the page shows an address other
  /// than `urlBefore`, or its load ends, fails, or is stopped.
  func showUntilLoaded(_ url: URL, replacing urlBefore: URL?) {
    requestWatcher?.cancel()
    request = (url, urlBefore)
    requestWatcher = Task { [weak self] in
      let states = Observations { [weak self] in
        self.map {
          LoadState(
            url: $0.page.currentURL,
            isLoading: $0.page.isLoading,
            hasFailed: $0.page.lastNavigationFailure != nil)
        }
      }
      var hasStarted = false
      for await state in states {
        guard let state, !Task.isCancelled else { return }

        if state.url != urlBefore || state.hasFailed { break }
        if state.isLoading {
          hasStarted = true
        } else if hasStarted {
          break
        }
      }
      guard !Task.isCancelled else { return }

      self?.request = nil
    }
  }

  /// Shows the page's own address again.
  func forgetRequestedURL() {
    requestWatcher?.cancel()
    requestWatcher = nil
    request = nil
  }

  /// Asks the address bar to give up the focus, as a click elsewhere does.
  func leaveAddressBar() {
    isAddressBarLeaveRequested = true
  }

  /// Called by the address bar once it has given up the focus it was asked
  /// to.
  func addressBarLeft() {
    isAddressBarLeaveRequested = false
  }
}
