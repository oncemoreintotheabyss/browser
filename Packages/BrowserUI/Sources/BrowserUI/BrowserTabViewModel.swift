import EngineInterface
import Foundation
import Observation
import SwiftUI

/// The state and actions behind one browser tab: a page from some engine,
/// plus what the person is typing into the address bar.
@MainActor
@Observable
final class BrowserTabViewModel {
  /// The name of the engine rendering this tab.
  let engineName: String

  private let page: any Page

  /// What has been typed into the address bar and not yet submitted.
  /// `nil` when the address bar is showing the page's own URL.
  private var typedAddress: String?

  /// How many times the address bar has been asked to take the focus. The
  /// address bar focuses itself each time this changes; a count, not a flag,
  /// so that asking twice in a row is two changes.
  private(set) var addressBarFocusRequestCount = 0

  /// Where address bar text that is not an address is sent.
  private let searchProvider: SearchProvider

  convenience init(engine: any Engine, searchProvider: SearchProvider) {
    self.init(engineName: engine.name, page: engine.makePage(), searchProvider: searchProvider)
  }

  init(engineName: String, page: any Page, searchProvider: SearchProvider) {
    self.engineName = engineName
    self.page = page
    self.searchProvider = searchProvider
  }

  /// The text in the address bar: what is being typed, or else the URL of
  /// what the tab is showing.
  var addressText: String {
    get { typedAddress ?? shownURL?.absoluteString ?? "" }
    set { typedAddress = newValue }
  }

  /// The tab's title: the page's title, or its host while it has none.
  /// A failed navigation is titled by the host that failed.
  var title: String {
    guard navigationFailure != nil || page.title.isEmpty else { return page.title }

    return shownURL?.host() ?? "New Tab"
  }

  /// Why the tab is showing an error instead of the page, or `nil` when it is
  /// showing the page. A navigation that was merely stopped is not an error.
  var navigationFailure: NavigationFailure? {
    guard let failure = page.lastNavigationFailure, failure.reason != .cancelled else { return nil }

    return failure
  }

  /// The URL of what the tab is showing: the address that failed when it is
  /// showing a failure, the page's own otherwise.
  private var shownURL: URL? {
    navigationFailure?.url ?? page.currentURL
  }

  var isLoading: Bool {
    page.isLoading
  }

  /// How far along the current load is, from `0.0` to `1.0`.
  var progress: Double {
    page.estimatedProgress
  }

  var canGoBack: Bool {
    page.canGoBack
  }

  var canGoForward: Bool {
    page.canGoForward
  }

  /// The engine's view of the page.
  var content: AnyView {
    page.contentView
  }

  func load(_ url: URL) {
    typedAddress = nil
    page.load(url)
  }

  /// Loads what is in the address bar: the address, or a web search for text
  /// that is not one. Does nothing when there is no text.
  func submitAddress() {
    let typed = TypedAddress(text: addressText)
    let searchURL = typed.searchTerms.flatMap(searchProvider.searchURL(for:))
    guard let url = typed.url ?? searchURL else { return }

    load(url)
  }

  /// Puts the page's URL back in the address bar.
  func discardTypedAddress() {
    typedAddress = nil
  }

  func goBack() {
    typedAddress = nil
    page.goBack()
  }

  func goForward() {
    typedAddress = nil
    page.goForward()
  }

  /// Stops the load in progress, or reloads when there is none. Reloading a
  /// tab that is showing a failure retries the navigation that failed.
  func reloadOrStop() {
    guard !page.isLoading else { return stopLoading() }

    reload()
  }

  /// Whether there is anything to load again.
  var canReload: Bool {
    shownURL != nil
  }

  /// Loads what the tab is showing again. When that is a failure, this
  /// retries the navigation that failed.
  func reload() {
    retryFailedNavigation()
  }

  func stopLoading() {
    page.stopLoading()
  }

  /// Asks the address bar to take the keyboard focus and select its text,
  /// ready for a new address to be typed over it.
  func focusAddressBar() {
    addressBarFocusRequestCount += 1
  }

  /// Loads the address that failed again. The engine's page still holds the
  /// content from before the failure, so a plain reload would load that.
  func retryFailedNavigation() {
    typedAddress = nil
    guard let url = navigationFailure?.url else { return page.reload() }

    page.load(url)
  }
}
