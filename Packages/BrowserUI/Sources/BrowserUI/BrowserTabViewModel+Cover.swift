import Foundation
import Observation

/// The cover over a flagged page: hidden from whoever flagged it until they
/// ask to see it, in this tab, for as long as the tab stays on it.
extension BrowserTabViewModel {
  /// Whether the page is flagged and has not been asked for.
  var isCovered: Bool {
    isCovered(pageURL)
  }

  /// Whether ``snapshot`` is of such a page. It can be when the page is
  /// not, for the moment between the tab leaving a flagged page and the
  /// next page's snapshot.
  var isSnapshotCovered: Bool {
    isCovered(snapshotURL)
  }

  private func isCovered(_ url: URL?) -> Bool {
    guard let url, let pageActions else { return false }

    return pageActions.isOn(.flag, forPageAt: url) && url.withoutFragment != uncoveredURL
  }

  /// Uncovers the page until the tab leaves it: going to another place in
  /// the page is not leaving it. The page stays flagged.
  func showCoveredPage() {
    guard let url = pageURL?.withoutFragment else { return }

    uncoveredURL = url
    coverWatcher?.cancel()
    coverWatcher = Task { [weak self] in
      let urls = Observations { [weak self] in self?.page.currentURL?.withoutFragment }
      for await current in urls where current != url { break }
      guard !Task.isCancelled else { return }

      self?.uncoveredURL = nil
    }
  }

  /// Covers the page again if it is flagged, as when it is flagged anew.
  func coverAgain() {
    coverWatcher?.cancel()
    coverWatcher = nil
    uncoveredURL = nil
  }

  /// Covers the pages flagged in `pageActions`, and keeps each silent while
  /// it or its article covers it, whichever engine's page it is.
  func coverPages(flaggedIn pageActions: PageActionLibrary) {
    self.pageActions = pageActions
    mediaWatcher?.cancel()
    mediaWatcher = Task { [weak self] in
      let changes = Observations { [weak self] in
        self?.isSoundOutOfDate
      }
      for await case true? in changes {
        guard let self else { return }

        page.isMediaSuspended = shouldBeSilent
        reader.article?.isMediaSuspended = isPageCovered
      }
    }
  }

  private var isSoundOutOfDate: Bool {
    page.isMediaSuspended != shouldBeSilent
      || (reader.article.map { $0.isMediaSuspended != isPageCovered } ?? false)
  }

  /// Whether the page is out of sight, behind its cover or its article.
  private var shouldBeSilent: Bool {
    isPageCovered || reader.article != nil
  }

  /// Whether the page is one that is covered, going by its own address, not
  /// ``pageURL``: behind the error of a navigation that failed, the page
  /// from before it is still there.
  private var isPageCovered: Bool {
    isCovered(page.currentURL)
  }
}
