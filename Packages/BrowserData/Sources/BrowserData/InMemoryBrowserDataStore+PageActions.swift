public import Foundation

extension InMemoryBrowserDataStore: PageActionStore {
  public func pageActions() -> [URL: Set<String>] {
    actionsByPage
  }

  public func setPageAction(_ action: String, isOn: Bool, forPageAt url: URL) {
    var actions = actionsByPage[url] ?? []
    if isOn {
      actions.insert(action)
    } else {
      actions.remove(action)
    }
    actionsByPage[url] = actions.isEmpty ? nil : actions
  }
}
