import EngineInterface
import Foundation
import SwiftUI
import WebKit

/// A page backed by WebKit's `WebPage`.
///
/// Every state property but one forwards to the `WebPage`, which is itself
/// observable, so observers of this page are tracking the `WebPage`
/// underneath. The exception is ``lastNavigationFailure``: `WebPage` reports
/// failures only as errors thrown by its navigation sequences, so this page
/// watches `WebPage.navigations` and keeps the latest failure itself.
@MainActor
@Observable
final class WebKitPage: Page {
  @ObservationIgnored private let downloads = WebKitDownloadStarter()
  @ObservationIgnored private let links = WebKitLinkFollower()
  @ObservationIgnored private let webPage: WebPage
  @ObservationIgnored private let scrollMemory = WebKitScrollMemory()

  /// What find in page last looked for and found. Changed in
  /// `WebKitPage+Find`.
  @ObservationIgnored var findText = ""
  @ObservationIgnored var findResult = FindResult.none
  @ObservationIgnored private var navigationWatcher: Task<Void, Never>?
  @ObservationIgnored private var iconLoad: Task<Void, Never>?

  private(set) var lastNavigationFailure: NavigationFailure?
  private(set) var icon: PageIcon?
  private var storedZoom = 1.0

  /// Applied as CSS `zoom` on the root element, now and after each
  /// navigation finishes, since a new document starts at its own size.
  var zoom: Double {
    get { storedZoom }
    set {
      storedZoom = PageZoom.limited(newValue)
      applyZoom()
      placeTextFile()
    }
  }

  var isMediaSuspended = false {
    didSet { applyMediaSuspension() }
  }

  /// Applied to a text file's document as soon as it takes over, so that
  /// its text does not move once seen.
  var topInset = 0.0 {
    didSet { placeTextFile() }
  }

  var downloadsFolder: URL {
    get { downloads.folder }
    set { downloads.folder = newValue }
  }

  var downloadStarted: ((any Download) -> Void)? {
    get { downloads.started }
    set { downloads.started = newValue }
  }

  var linkFollowed: ((URL) -> Void)? {
    get { links.followed }
    set { links.followed = newValue }
  }

  init() {
    webPage = WebPage(
      navigationDecider: WebKitNavigationDecider(downloads: downloads, links: links))
    links.webPage = webPage
    navigationWatcher = Task { [weak self, webPage] in
      await Self.watchNavigations(
        of: webPage,
        report: { failure in self?.lastNavigationFailure = failure },
        committed: {
          self?.scrollMemory.forget()
          self?.placeTextFile()
        },
        finished: {
          self?.applyZoom()
          self?.placeTextFile()
          self?.loadIcon()
        }
      )
    }
  }

  isolated deinit {
    navigationWatcher?.cancel()
    iconLoad?.cancel()
  }

  var currentURL: URL? {
    webPage.url
  }

  var title: String {
    webPage.title
  }

  var isLoading: Bool {
    webPage.isLoading
  }

  var estimatedProgress: Double {
    webPage.estimatedProgress
  }

  var canGoBack: Bool {
    !webPage.backForwardList.backList.isEmpty
  }

  var canGoForward: Bool {
    !webPage.backForwardList.forwardList.isEmpty
  }

  var contentView: AnyView {
    AnyView(WebKitContentView(webPage: webPage, scrollMemory: scrollMemory))
  }

  func load(_ url: URL) {
    lastNavigationFailure = nil
    webPage.load(url)
  }

  func load(html: String, baseURL: URL) {
    lastNavigationFailure = nil
    webPage.load(html: html, baseURL: baseURL)
  }

  func reload() {
    lastNavigationFailure = nil
    webPage.reload()
  }

  func stopLoading() {
    webPage.stopLoading()
  }

  func goBack() {
    guard let previous = webPage.backForwardList.backList.last else { return }

    lastNavigationFailure = nil
    webPage.load(previous)
  }

  func goForward() {
    guard let next = webPage.backForwardList.forwardList.first else { return }

    lastNavigationFailure = nil
    webPage.load(next)
  }

  /// WebKit's image export of `region`, which works for a page in no view.
  func snapshot(of region: CGRect, width: Double) async -> CGImage? {
    guard webPage.url != nil, region.width > 0, region.height > 0, width >= 1 else { return nil }

    let configuration = WebPage.ExportedContentConfiguration.image(
      region: .rect(region), snapshotWidth: width)
    guard let data = try? await webPage.exported(as: configuration) else { return nil }

    let height = (width * region.height / region.width).rounded()
    return SnapshotImage.image(from: data, width: Int(width), height: max(1, Int(height)))
  }

  /// Finds and fetches the icon of the document that just finished loading,
  /// replacing any fetch still under way for an earlier one.
  private func loadIcon() {
    iconLoad?.cancel()
    iconLoad = Task { [weak self, webPage] in
      let session = await WebKitCookieSession.session()
      defer { session.finishTasksAndInvalidate() }
      let icon = await WebKitIconLoader(webPage: webPage, session: session).load()
      guard !Task.isCancelled else { return }

      self?.icon = icon
    }
  }

  /// Runs one of the engine's own scripts in the page, out of its scripts'
  /// reach. A page that cannot run it answers `nil`.
  func callScript(_ script: String, _ arguments: [String: Any]) async -> Any? {
    try? await webPage.callJavaScript(script, arguments: arguments, contentWorld: .defaultClient)
  }

  /// Sets the document's zoom to ``zoom``, from the client content world.
  private func applyZoom() {
    let zoom = storedZoom
    Task { [webPage] in
      _ = try? await webPage.callJavaScript(
        "document.documentElement.style.zoom = String(zoom);",
        arguments: ["zoom": zoom], contentWorld: .defaultClient)
    }
  }

  /// The zoom the document has, for tests.
  func appliedZoom() async -> String? {
    try? await webPage.callJavaScript(
      "return document.documentElement.style.zoom;", contentWorld: .defaultClient) as? String
  }

  /// Has WebKit hold or release the page's media as ``isMediaSuspended``
  /// says when it is asked, so that the last of several changes holds.
  private func applyMediaSuspension() {
    Task { [weak self, webPage] in
      guard let self else { return }

      await webPage.setAllMediaPlaybackSuspended(isMediaSuspended)
    }
  }

  /// Follows every navigation of `webPage`, whoever started it, and reports
  /// `nil` when one starts, a failure when one fails, when its document takes
  /// over from the last, and when it finishes.
  ///
  /// `WebPage.navigations` ends by throwing when a navigation fails, so each
  /// failure is followed by subscribing again. It ends without throwing when
  /// the task is cancelled, which is what stops the loop.
  private static func watchNavigations(
    of webPage: WebPage,
    report: @MainActor (NavigationFailure?) -> Void,
    committed: @MainActor () -> Void,
    finished: @MainActor () -> Void
  ) async {
    while !Task.isCancelled {
      do {
        for try await event in webPage.navigations {
          switch event {
          case .startedProvisionalNavigation: report(nil)
          case .committed: committed()
          case .finished: finished()
          default: break
          }
        }
        return
      } catch {
        let failure = WebKitNavigationFailure(error: error)
        // A navigation cancelled to download instead is not a failure.
        guard !failure.isInterruptedByPolicy else { continue }

        report(failure.navigationFailure)
      }
    }
  }
}
