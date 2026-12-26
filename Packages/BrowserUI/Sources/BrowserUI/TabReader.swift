import BrowserData
import EngineInterface
import Foundation
import Observation

/// Reader mode in one tab: the article laid over the page, and the word that
/// there is none. `BrowserTabViewModel+Reader` decides which when.
@MainActor
@Observable
final class TabReader {
  /// The page showing the article, or `nil` while the tab's own page shows.
  private(set) var article: (any Page)?

  /// Whether the tab is saying that no article was found.
  private(set) var isNoticeShown = false

  /// How articles are drawn. The one showing takes a new zoom at once.
  var settings = ReaderSettings() {
    didSet { article?.zoom = settings.zoom }
  }

  /// Called when the zoom is changed in this tab, to change it everywhere.
  @ObservationIgnored var zoomChanged: ((Double) -> Void)?

  /// How long the notice shows.
  @ObservationIgnored var noticeDuration = Duration.seconds(4)

  /// The page and address the article or the notice belongs to.
  @ObservationIgnored var place: ReaderState.Place?

  /// Follows the tab, and makes the article for where it is.
  @ObservationIgnored var watcher: Task<Void, Never>?
  @ObservationIgnored var making: Task<Void, Never>?

  @ObservationIgnored private var html: String?
  @ObservationIgnored private var noticeTimer: Task<Void, Never>?

  isolated deinit {
    watcher?.cancel()
    making?.cancel()
    noticeTimer?.cancel()
  }

  /// Whether the article showing was made from `html`, and not asked for
  /// again since.
  func isShowing(_ html: String) -> Bool {
    article != nil && self.html == html
  }

  /// Has the next article shown afresh, though it be the same as this one,
  /// as a reload asks for.
  func expectReload() {
    html = nil
  }

  /// Lays `article`, which shows `html`, over the page.
  func show(_ article: any Page, of html: String) {
    self.article = article
    self.html = html
  }

  /// Draws every article at `zoom`, from now on.
  func setZoom(_ zoom: Double) {
    settings.zoom = zoom
    zoomChanged?(zoom)
  }

  func removeArticle() {
    article = nil
    html = nil
  }

  /// Says for a few seconds that no article was found.
  func showNotice() {
    isNoticeShown = true
    noticeTimer?.cancel()
    noticeTimer = Task { [weak self, noticeDuration] in
      try? await Task.sleep(for: noticeDuration)
      guard !Task.isCancelled else { return }

      self?.isNoticeShown = false
    }
  }

  func hideNotice() {
    noticeTimer?.cancel()
    isNoticeShown = false
  }
}
