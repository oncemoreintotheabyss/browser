import BrowserData
import EngineInterface
import Foundation
import Observation

/// The state and actions behind one browser window: its tabs, which one is
/// selected, and the engines a tab can be rendered with.
@MainActor
@Observable
final class BrowserWindowViewModel {
  /// The engines a tab in this window can use. The first is the one a new
  /// tab gets when none is asked for.
  let engines: [any Engine]

  /// The window's tabs, in the order the tab bar shows them.
  private(set) var tabs: [BrowserTabViewModel] = []

  private var selectedTabID: BrowserTabViewModel.ID?

  /// Whether this window has had a tab. Tells a window that has not opened
  /// its first tab yet from one whose tabs have all been closed.
  private var hasOpenedTab = false

  private let searchProvider: SearchProvider

  init(engines: [any Engine], searchProvider: SearchProvider) {
    self.engines = engines
    self.searchProvider = searchProvider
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

  /// Opens a tab next to the selected one and selects it.
  ///
  /// - Parameters:
  ///   - engine: The engine to render the tab with, or `nil` for the first of ``engines``.
  ///   - url: What to load, or `nil` for an empty tab with the address bar ready for typing.
  /// - Returns: The new tab, or `nil` when there is no engine to render it with.
  @discardableResult
  func openTab(engine: (any Engine)? = nil, loading url: URL? = nil) -> BrowserTabViewModel? {
    guard let engine = engine ?? engines.first else { return nil }

    let tab = BrowserTabViewModel(engine: engine, searchProvider: searchProvider)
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

  private func selectTab(atOffset offset: Int) {
    guard let selectedTabIndex else { return }

    let index = (selectedTabIndex + offset + tabs.count) % tabs.count
    selectedTabID = tabs[index].id
  }
}
