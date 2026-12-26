import BrowserData
import CoreGraphics
import EngineInterface
import Foundation
import Observation

/// The state and actions behind one browser tab: a page from some engine,
/// plus what the person is typing into the address bar.
@MainActor
@Observable
final class BrowserTabViewModel: Identifiable {
  /// The tab's find bar.
  let findBar = FindBar()

  /// What tells this tab apart from the others in its window. A tab keeps
  /// its identity when it changes engines.
  let id = UUID()

  /// The engine rendering this tab.
  private(set) var engine: any Engine

  /// The page this tab shows, made by ``engine``.
  private(set) var page: any Page

  /// The top of the page, for the tabs drawer's thumbnails, or `nil` until
  /// one has been taken. Taken by `BrowserTabViewModel+Snapshot`.
  var snapshot: CGImage?

  /// The page ``snapshot`` was taken of.
  var snapshotURL: URL?

  /// Which pages are flagged, and the flagged page this tab shows anyway,
  /// until it leaves it. Used in `BrowserTabViewModel+Cover`.
  @ObservationIgnored var pageActions: PageActionLibrary?
  var uncoveredURL: URL?
  @ObservationIgnored var coverWatcher: Task<Void, Never>?

  /// Keeps the page silent while it is covered.
  @ObservationIgnored var mediaWatcher: Task<Void, Never>?

  /// Reader mode, which `BrowserTabViewModel+Reader` runs.
  let reader = TabReader()

  /// What has been typed into the address bar and not yet submitted.
  /// `nil` when the address bar is showing the page's own URL. Suggestions
  /// follow it.
  private(set) var typedAddress: String? {
    didSet { suggestForTypedAddress() }
  }

  /// The pages suggested for what is typed, or `nil` when the tab has
  /// nowhere to find them.
  let suggestions: AddressSuggestions?

  @ObservationIgnored var suggestionUpdate: Task<Void, Never>?

  /// Whether the address bar has been asked to take the focus and has not
  /// done so yet. The request waits here until an address bar is on screen
  /// to honor it, so it can be made of a tab that is not showing yet.
  private(set) var isAddressBarFocusRequested = false

  /// Whether the address bar has been asked to give up the keyboard focus,
  /// as it does once an address is submitted, and has not done so yet.
  var isAddressBarLeaveRequested = false

  /// The address a load was asked for and the page's address when it was,
  /// shown in the address bar from the moment the load starts until the
  /// page shows another address or the load ends. Engines change the page's
  /// URL only once the new page arrives. Kept by
  /// `BrowserTabViewModel+RequestedURL`.
  var request: (url: URL, urlBefore: URL?)?
  @ObservationIgnored var requestWatcher: Task<Void, Never>?

  /// Where address bar text that is not an address is sent.
  var searchProvider: SearchProvider

  /// Watches the page and records its visits, while there is a history to
  /// record them in.
  @ObservationIgnored private var historyWatcher: Task<Void, Never>?

  /// Hands the page's icons to the shared site icons.
  @ObservationIgnored var iconWatcher: Task<Void, Never>?

  /// Where the page's downloads are listed.
  @ObservationIgnored let downloads: DownloadList?

  /// Where zoom is remembered per site, whether this tab saves to it, and
  /// the task applying it. Used in `BrowserTabViewModel+Zoom`.
  @ObservationIgnored let zoomStore: (any ZoomStore)?
  @ObservationIgnored let savesZoom: Bool
  @ObservationIgnored var zoomWatcher: Task<Void, Never>?

  convenience init(
    engine: any Engine,
    searchProvider: SearchProvider,
    history: (any HistoryStore)? = nil,
    suggestionStore: (any BrowserDataStore)? = nil,
    siteIcons: SiteIcons? = nil,
    downloads: DownloadList? = nil,
    zoomStore: (any ZoomStore)? = nil,
    restoredURL: URL? = nil
  ) {
    self.init(
      engine: engine,
      page: engine.makePage(),
      searchProvider: searchProvider,
      history: history,
      suggestionStore: suggestionStore,
      siteIcons: siteIcons,
      downloads: downloads,
      zoomStore: zoomStore,
      restoredURL: restoredURL
    )
  }

  /// - Parameters:
  ///   - page: A page made by `engine`. Passed in so a test can keep hold of
  ///     the page its tab is showing.
  ///   - history: Where the tab records the pages it shows, or `nil` to
  ///     record nothing, as a private window will.
  ///   - suggestionStore: Where the address bar finds pages to suggest, or
  ///     `nil` to suggest nothing.
  ///   - siteIcons: Where the page's icons go to be shown, and saved when
  ///     the tab records history, or `nil` to show none.
  ///   - downloads: Where the page's downloads are listed, or `nil` to
  ///     list none.
  ///   - zoomStore: Where zoom is remembered per site, or `nil` to keep
  ///     every page at its own size until zoomed. Zoom is saved only when
  ///     the tab records history.
  ///   - restoredURL: The address a restored tab is about to load again,
  ///     which is not recorded as a new visit when it does.
  init(
    engine: any Engine,
    page: any Page,
    searchProvider: SearchProvider,
    history: (any HistoryStore)? = nil,
    suggestionStore: (any BrowserDataStore)? = nil,
    siteIcons: SiteIcons? = nil,
    downloads: DownloadList? = nil,
    zoomStore: (any ZoomStore)? = nil,
    restoredURL: URL? = nil
  ) {
    self.engine = engine
    self.zoomStore = zoomStore
    savesZoom = history != nil
    self.downloads = downloads
    downloads?.connect(page)
    self.page = page
    self.searchProvider = searchProvider
    suggestions = suggestionStore.map { AddressSuggestions(store: $0) }
    if let history {
      watchVisits(recordingIn: history, restoredURL: restoredURL)
    }
    if let zoomStore {
      watchZoom(in: zoomStore)
    }
    if let siteIcons {
      watchIcons(keepingIn: siteIcons, saving: history != nil)
    }
  }

  isolated deinit {
    historyWatcher?.cancel()
    iconWatcher?.cancel()
    zoomWatcher?.cancel()
    coverWatcher?.cancel()
    mediaWatcher?.cancel()
    suggestionUpdate?.cancel()
  }

  /// Follows the page's state, whichever engine's page it is, and tells
  /// `history` about each visit and title the ``VisitRecorder`` picks out.
  /// Changes are written one at a time, in order. A store that fails to
  /// record is ignored: losing a visit must not disturb browsing.
  private func watchVisits(recordingIn history: any HistoryStore, restoredURL: URL?) {
    historyWatcher = Task { [weak self] in
      var recorder = VisitRecorder(restoredURL: restoredURL)
      let snapshots = Observations { [weak self] in
        self.map { PageSnapshot(of: $0.page) }
      }
      for await snapshot in snapshots {
        guard let snapshot, let change = recorder.change(for: snapshot) else { continue }

        switch change {
        case .visit(let url, let title):
          _ = try? await history.recordVisit(url: url, title: title, at: .now)
        case .title(let title, let url):
          try? await history.updateTitle(title, for: url)
        }
      }
    }
  }

  /// The name of the engine rendering this tab.
  var engineName: String {
    engine.name
  }

  /// The stable identifier of the engine rendering this tab.
  var engineIdentifier: String {
    engine.identifier
  }

  /// What a saved session keeps of this tab: the address it is showing (the
  /// one that failed, when it is showing a failure), the page's title, and
  /// the engine.
  var savedTab: SavedTab {
    SavedTab(url: shownURL, title: page.title, engineIdentifier: engine.identifier)
  }

  /// Renders this tab with another engine: a new page from that engine takes
  /// over, and loads what the tab was showing. The tab's history does not
  /// carry over, because a history belongs to an engine's page. Does nothing
  /// when the tab already uses that engine.
  func switchEngine(to newEngine: any Engine) {
    guard newEngine.identifier != engine.identifier else { return }

    let url = shownURL
    forgetRequestedURL()
    engine = newEngine
    findBar.hide()
    let (topInset, zoom) = (page.topInset, page.zoom)
    page = newEngine.makePage()
    page.topInset = topInset
    page.zoom = zoom
    downloads?.connect(page)
    if let url {
      page.load(url)
    }
  }

  /// The text in the address bar: what is being typed, or else the URL of
  /// what the tab is showing.
  ///
  /// Setting the text it already shows is not typing. A macOS text field
  /// writes its text back when it ends editing, after a submitted address
  /// has started loading; taken as typing, that would bring up suggestions
  /// for the page's own address.
  var addressText: String {
    get { typedAddress ?? shownURL?.absoluteString ?? "" }
    set {
      guard typedAddress != nil || newValue != addressText else { return }

      typedAddress = newValue
    }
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

  /// The address of the page the tab is showing, for bookmarking it, or
  /// `nil` when it is showing a failure or nothing.
  var pageURL: URL? {
    navigationFailure == nil ? page.currentURL : nil
  }

  /// The page's own title. Empty when it has none.
  var pageTitle: String {
    page.title
  }

  /// The URL of what the tab is showing: the address that failed when it is
  /// showing a failure, the page's own otherwise.
  private var shownURL: URL? {
    navigationFailure?.url ?? requestedURL ?? page.currentURL
  }

  /// The address a load was asked for, while the page still shows the one
  /// from before it.
  private var requestedURL: URL? {
    guard let request, page.currentURL == request.urlBefore else { return nil }

    return request.url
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

  func load(_ url: URL) {
    typedAddress = nil
    let urlBefore = page.currentURL
    page.load(url)
    showUntilLoaded(url, replacing: urlBefore)
  }

  /// Loads what is in the address bar: the highlighted suggestion, else the
  /// address, or a web search for text that is not one, and asks the address
  /// bar to give up the focus. Does nothing when there is no text.
  func submitAddress() {
    let typed = TypedAddress(text: addressText)
    let searchURL = typed.searchTerms.flatMap(searchProvider.searchURL(for:))
    guard let url = highlightedSuggestion?.url ?? typed.url ?? searchURL else { return }

    load(url)
    isAddressBarLeaveRequested = true
  }

  /// Puts the page's URL back in the address bar.
  func discardTypedAddress() {
    typedAddress = nil
  }

  func goBack() {
    typedAddress = nil
    forgetRequestedURL()
    page.goBack()
  }

  func goForward() {
    typedAddress = nil
    forgetRequestedURL()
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
    forgetRequestedURL()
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
    forgetRequestedURL()
    guard let url = navigationFailure?.url else {
      reader.expectReload()
      return page.reload()
    }

    page.load(url)
  }
}
