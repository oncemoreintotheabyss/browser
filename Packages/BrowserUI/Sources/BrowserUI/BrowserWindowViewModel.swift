import BrowserData
import EngineInterface
import Foundation
import Observation

/// The state and actions behind one browser window: its tabs, which one is
/// selected, and the engines a tab can be rendered with.
@MainActor
@Observable
final class BrowserWindowViewModel: Identifiable {
  /// What tells this window apart from the others. The app's window scene
  /// presents it as the window's value, so the window can be brought
  /// forward by opening that value.
  let id = UUID()

  /// Whether the window's scene presents ``id`` as its value, so that
  /// opening the value brings this window forward. False where the app's
  /// window scene takes no value.
  var isPresentedByID = false

  /// The engines a tab in this window can use. The first is the one a new
  /// tab gets when none is asked for.
  let engines: [any Engine]

  /// The window's tabs, in the order the tab bar shows them.
  private(set) var tabs: [BrowserTabViewModel] = []

  private var selectedTabID: BrowserTabViewModel.ID?

  /// Whether this window has had a tab. Tells a window that has not opened
  /// its first tab yet from one whose tabs have all been closed.
  private var hasOpenedTab = false

  /// Where address bar text that is not an address is sent, by every tab in
  /// the window.
  var searchProvider: SearchProvider {
    didSet {
      for tab in tabs {
        tab.searchProvider = searchProvider
      }
    }
  }

  /// How every tab in the window draws articles.
  var readerSettings: ReaderSettings {
    didSet {
      for tab in tabs {
        tab.reader.settings = readerSettings
      }
    }
  }

  /// Called when a tab changes the zoom of articles.
  @ObservationIgnored var readerZoomChanged: ((Double) -> Void)?

  /// Where the window's tabs find bookmarks and history, or `nil` for none.
  private let store: (any BrowserDataStore)?

  /// Where the window's tabs show their pages' icons, or `nil` for none.
  private let siteIcons: SiteIcons?

  /// Where the window's tabs list their downloads, or `nil` for none.
  private let downloads: DownloadList?

  /// Where the window's tabs find which pages are flagged, or `nil` to
  /// cover none.
  private let pageActions: PageActionLibrary?

  /// Whether the window's tabs record the pages they show in history. A
  /// private window will not.
  private let recordsHistory: Bool

  init(
    engines: [any Engine],
    searchProvider: SearchProvider,
    store: (any BrowserDataStore)? = nil,
    siteIcons: SiteIcons? = nil,
    downloads: DownloadList? = nil,
    pageActions: PageActionLibrary? = nil,
    readerSettings: ReaderSettings = ReaderSettings(),
    recordsHistory: Bool = true
  ) {
    self.downloads = downloads
    self.engines = engines
    self.pageActions = pageActions
    self.readerSettings = readerSettings
    self.searchProvider = searchProvider
    self.store = store
    self.siteIcons = siteIcons
    self.recordsHistory = recordsHistory
  }

  /// What a saved session keeps of this window: its tabs in order, which
  /// one is selected, and how its drawers are left.
  var savedWindow: SavedWindow {
    SavedWindow(
      tabs: tabs.map(\.savedTab), selectedTabIndex: selectedTabIndex, drawers: drawers.saved)
  }

  /// Opens the tabs of a saved window after any this window has, each with
  /// the engine it had (or the first engine, when that one is gone), loading
  /// the address it was showing, selects the tab that was selected, and puts
  /// the drawers back as they were left.
  func restore(_ savedWindow: SavedWindow) {
    if let savedDrawers = savedWindow.drawers {
      drawers.restore(savedDrawers)
    }
    let restoredTabs = savedWindow.tabs.compactMap(makeTab(restoring:))
    guard !restoredTabs.isEmpty else { return }

    tabs.append(contentsOf: restoredTabs)
    let selectedIndex = savedWindow.selectedTabIndex.flatMap { index in
      restoredTabs.indices.contains(index) ? index : nil
    }
    selectedTabID = restoredTabs[selectedIndex ?? 0].id
    hasOpenedTab = true
  }

  private func makeTab(restoring savedTab: SavedTab) -> BrowserTabViewModel? {
    let savedEngine = engines.first { $0.identifier == savedTab.engineIdentifier }
    guard let engine = savedEngine ?? engines.first else { return nil }

    let tab = makeTab(engine: engine, restoredURL: savedTab.url)
    if let url = savedTab.url {
      tab.load(url)
    }
    return tab
  }

  private func makeTab(engine: any Engine, restoredURL: URL? = nil) -> BrowserTabViewModel {
    let tab = BrowserTabViewModel(
      engine: engine,
      searchProvider: searchProvider,
      history: recordsHistory ? store : nil,
      suggestionStore: store,
      siteIcons: siteIcons,
      downloads: downloads,
      zoomStore: store,
      restoredURL: restoredURL
    )
    if let pageActions {
      tab.coverPages(flaggedIn: pageActions)
      tab.reader.settings = readerSettings
      tab.reader.zoomChanged = { [weak self] in self?.readerZoomChanged?($0) }
      tab.watchReaderMode()
    }
    return tab
  }

  /// The tab the window is showing, or `nil` when it has no tabs.
  var selectedTab: BrowserTabViewModel? {
    tabs.first { $0.id == selectedTabID }
  }

  /// Whether there is more than one engine to choose between, and so whether
  /// the window should show which engine a tab uses and let it be chosen.
  var offersEngineChoice: Bool {
    engines.count > 1
  }

  /// Whether every tab this window had has been closed. The window closes
  /// itself when this becomes true.
  var hasNoTabsLeft: Bool {
    hasOpenedTab && tabs.isEmpty
  }

  /// The window's drawers beside the page, on macOS.
  let drawers = WindowDrawers()

  /// The sheet the window is showing over its tabs, if any.
  var presentedSheet: BrowserSheet?

  /// Whether the window is asking which file to open (File › Open File…).
  var isChoosingFile = false

  /// Shows `url` in the selected tab, or in a new tab when there is none.
  func show(_ url: URL) {
    guard let selectedTab else {
      openTab(loading: url)
      return
    }

    selectedTab.load(url)
  }

  /// Opens a tab next to the selected one and selects it.
  ///
  /// - Parameters:
  ///   - engine: The engine to render the tab with, or `nil` for the first of ``engines``.
  ///   - url: What to load, or `nil` for an empty tab with the address bar ready for typing.
  /// - Returns: The new tab, or `nil` when there is no engine to render it with.
  @discardableResult
  func openTab(engine: (any Engine)? = nil, loading url: URL? = nil) -> BrowserTabViewModel? {
    guard let engine = engine ?? engines.first else { return nil }

    let tab = makeTab(engine: engine)
    if let url {
      tab.load(url)
    } else {
      tab.focusAddressBar()
    }

    let index = selectedTabIndex.map { $0 + 1 } ?? tabs.endIndex
    tabs.insert(tab, at: index)
    selectedTabID = tab.id
    hasOpenedTab = true

    return tab
  }

  /// Shows the given tab. Does nothing when it is not one of this window's.
  func selectTab(id: BrowserTabViewModel.ID) {
    guard tabs.contains(where: { $0.id == id }) else { return }

    selectedTabID = id
  }

  /// Shows the tab after the selected one, or the first after the last.
  func selectNextTab() {
    selectTab(atOffset: 1)
  }

  /// Shows the tab before the selected one, or the last before the first.
  func selectPreviousTab() {
    selectTab(atOffset: -1)
  }

  /// Closes the given tab. When it was the selected one, the tab that takes
  /// its place in the row is selected, or the one before it at the end.
  func closeTab(id: BrowserTabViewModel.ID) {
    guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }

    tabs.remove(at: index)
    guard selectedTabID == id else { return }

    let neighborIndex = min(index, tabs.endIndex - 1)
    selectedTabID = tabs.indices.contains(neighborIndex) ? tabs[neighborIndex].id : nil
  }

  func closeSelectedTab() {
    guard let selectedTabID else { return }

    closeTab(id: selectedTabID)
  }

  /// Closes every tab, which closes the window.
  func closeAllTabs() {
    tabs.removeAll()
    selectedTabID = nil
  }

  private var selectedTabIndex: Int? {
    tabs.firstIndex { $0.id == selectedTabID }
  }

  /// Moves a tab to just before another, or to the end for `nil`. The
  /// selected tab stays selected. Does nothing when either is not one of
  /// this window's.
  func moveTab(id: BrowserTabViewModel.ID, before nextID: BrowserTabViewModel.ID?) {
    guard id != nextID, let index = tabs.firstIndex(where: { $0.id == id }) else { return }

    var newTabs = tabs
    let tab = newTabs.remove(at: index)
    if let nextID {
      guard let nextIndex = newTabs.firstIndex(where: { $0.id == nextID }) else { return }

      newTabs.insert(tab, at: nextIndex)
    } else {
      newTabs.append(tab)
    }
    tabs = newTabs
  }

  private func selectTab(atOffset offset: Int) {
    guard let selectedTabIndex else { return }

    let index = (selectedTabIndex + offset + tabs.count) % tabs.count
    selectedTabID = tabs[index].id
  }
}
