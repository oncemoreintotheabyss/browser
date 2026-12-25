import BrowserData
import Foundation
import Observation

/// The page actions nothing else records, such as Flag, as every window
/// shows them: which are on for each page, read from the store once and kept
/// up to date by the changes made through here.
///
/// All of them are in memory, so whether a page is flagged is known before
/// any of it shows. A store that fails keeps nothing between launches.
@MainActor
@Observable
final class PageActionLibrary {
  /// The actions that are on, by page, named by their raw values.
  private var actionsByPage: [URL: Set<String>] = [:]

  private let store: any PageActionStore

  init(store: any PageActionStore) {
    self.store = store
  }

  /// Reads every page's actions from the store.
  func load() async {
    actionsByPage = (try? await store.pageActions()) ?? [:]
  }

  /// Whether `action` is on for the page at `url`, its exact address.
  func isOn(_ action: PageAction, forPageAt url: URL) -> Bool {
    actionsByPage[url]?.contains(action.rawValue) ?? false
  }

  /// Switches `action` on or off for the page at `url`, at once, and saves
  /// it.
  func toggle(_ action: PageAction, forPageAt url: URL) async {
    let isOn = !isOn(action, forPageAt: url)
    if isOn {
      actionsByPage[url, default: []].insert(action.rawValue)
    } else {
      actionsByPage[url]?.remove(action.rawValue)
    }
    try? await store.setPageAction(action.rawValue, isOn: isOn, forPageAt: url)
  }
}
