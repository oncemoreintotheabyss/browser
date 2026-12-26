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
    await moveFlagsToWholePages()
  }

  /// Flags were once kept for an exact address. One kept for a place in a
  /// page becomes a flag for the page, so that it covers all of it and can
  /// be taken off.
  private func moveFlagsToWholePages() async {
    let flaggedPlaces = actionsByPage.keys.filter { url in
      url.fragment != nil && actionsByPage[url]?.contains(PageAction.flag.rawValue) == true
    }
    for place in flaggedPlaces {
      await set(.flag, isOn: true, at: place.withoutFragment)
      await set(.flag, isOn: false, at: place)
    }
  }

  /// Whether `action` is on for the page at `url`.
  func isOn(_ action: PageAction, forPageAt url: URL) -> Bool {
    actionsByPage[address(of: url, for: action)]?.contains(action.rawValue) ?? false
  }

  /// Switches `action` on or off for the page at `url`, at once, and saves
  /// it.
  func toggle(_ action: PageAction, forPageAt url: URL) async {
    let isOn = !isOn(action, forPageAt: url)
    await set(action, isOn: isOn, at: address(of: url, for: action))
  }

  /// Switches `action` off for the page at `url`, at once, and saves it.
  func turnOff(_ action: PageAction, forPageAt url: URL) async {
    guard isOn(action, forPageAt: url) else { return }

    await set(action, isOn: false, at: address(of: url, for: action))
  }

  /// The address `action` is kept under for the page at `url`: a flag is for
  /// the page at any place in it, the others for the exact address.
  private func address(of url: URL, for action: PageAction) -> URL {
    action == .flag ? url.withoutFragment : url
  }

  private func set(_ action: PageAction, isOn: Bool, at address: URL) async {
    if isOn {
      actionsByPage[address, default: []].insert(action.rawValue)
    } else {
      actionsByPage[address]?.remove(action.rawValue)
    }
    try? await store.setPageAction(action.rawValue, isOn: isOn, forPageAt: address)
  }
}
