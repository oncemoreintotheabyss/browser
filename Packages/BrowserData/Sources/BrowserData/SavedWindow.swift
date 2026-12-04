/// One window of a ``SavedSession``: its tabs in order and which one was
/// selected.
public struct SavedWindow: Codable, Equatable, Sendable {
  /// The tabs, in the order the tab bar showed them.
  public var tabs: [SavedTab]

  /// The position in ``tabs`` of the selected tab, or `nil` when there was
  /// none.
  public var selectedTabIndex: Int?

  public init(tabs: [SavedTab], selectedTabIndex: Int?) {
    self.tabs = tabs
    self.selectedTabIndex = selectedTabIndex
  }
}
