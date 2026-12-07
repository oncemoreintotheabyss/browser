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
  @ObservationIgnored private let webPage: WebPage
  @ObservationIgnored private var navigationWatcher: Task<Void, Never>?

  private(set) var lastNavigationFailure: NavigationFailure?
  private(set) var icon: PageIcon?

  var downloadsFolder: URL {
    get { downloads.folder }
    set { downloads.folder = newValue }
  }

  var downloadStarted: ((any Download) -> Void)? {
    get { downloads.started }
    set { downloads.started = newValue }
  }

  init() {
    webPage = WebPage(navigationDecider: WebKitNavigationDecider(downloads: downloads))
    navigationWatcher = Task { [weak self, webPage] in
      await Self.watchNavigations(of: webPage) { failure in
        self?.lastNavigationFailure = failure
      }
    }
  }

  isolated deinit {
    navigationWatcher?.cancel()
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
    AnyView(WebView(webPage))
  }

  func load(_ url: URL) {
    lastNavigationFailure = nil
    webPage.load(url)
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

  /// Follows every navigation of `webPage`, whoever started it, and reports
  /// `nil` when one starts and a failure when one fails.
  ///
  /// `WebPage.navigations` ends by throwing when a navigation fails, so each
  /// failure is followed by subscribing again. It ends without throwing when
  /// the task is cancelled, which is what stops the loop.
  private static func watchNavigations(
    of webPage: WebPage,
    report: @MainActor (NavigationFailure?) -> Void
  ) async {
    while !Task.isCancelled {
      do {
        for try await event in webPage.navigations where event == .startedProvisionalNavigation {
          report(nil)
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
