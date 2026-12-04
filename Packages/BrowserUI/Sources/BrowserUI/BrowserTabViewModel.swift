import BrowserData
import EngineInterface
import Foundation
import Observation
import SwiftUI

/// The state and actions behind one browser tab: a page from some engine,
/// plus what the person is typing into the address bar.
@MainActor
@Observable
final class BrowserTabViewModel: Identifiable {
  /// What tells this tab apart from the others in its window. A tab keeps
  /// its identity when it changes engines.
  let id = UUID()

  /// The engine rendering this tab.
  private(set) var engine: any Engine

  /// The page this tab shows, made by ``engine``.
  private var page: any Page

  /// What has been typed into the address bar and not yet submitted.
  /// `nil` when the address bar is showing the page's own URL.
  private var typedAddress: String?

  /// Whether the address bar has been asked to take the focus and has not
  /// done so yet. The request waits here until an address bar is on screen
  /// to honor it, so it can be made of a tab that is not showing yet.
  private(set) var isAddressBarFocusRequested = false

  /// Where address bar text that is not an address is sent.
  private let searchProvider: SearchProvider

  convenience init(engine: any Engine, searchProvider: SearchProvider) {
    self.init(engine: engine, page: engine.makePage(), searchProvider: searchProvider)
  }

  /// - Parameter page: A page made by `engine`. Passed in so a test can keep
  ///   hold of the page its tab is showing.
  init(engine: any Engine, page: any Page, searchProvider: SearchProvider) {
    self.engine = engine
    self.page = page
    self.searchProvider = searchProvider
  }

  /// The name of the engine rendering this tab.
  var engineName: String {
    engine.name
  }

  /// The stable identifier of the engine rendering this tab.
  var engineIdentifier: String {
    engine.identifier
  }

  /// Renders this tab with another engine: a new page from that engine takes
  /// over, and loads what the tab was showing. The tab's history does not
  /// carry over, because a history belongs to an engine's page. Does nothing
  /// when the tab already uses that engine.
  func switchEngine(to newEngine: any Engine) {
    guard newEngine.identifier != engine.identifier else { return }

    let url = shownURL
    engine = newEngine
    page = newEngine.makePage()
    if let url {
      page.load(url)
    }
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
    isAddressBarFocusRequested = true
  }

  /// Called by the address bar once it has taken the focus it was asked to.
  func addressBarTookFocus() {
    isAddressBarFocusRequested = false
  }

  /// Loads the address that failed again. The engine's page still holds the
  /// content from before the failure, so a plain reload would load that.
  func retryFailedNavigation() {
    typedAddress = nil
    guard let url = navigationFailure?.url else { return page.reload() }

    page.load(url)
  }
}
