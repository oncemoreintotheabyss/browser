/// One window of a ``SavedSession``: its tabs in order, which one was
/// selected, and how its drawers were left.
public struct SavedWindow: Codable, Equatable, Sendable {
  /// The tabs, in the order the tab bar showed them.
  public var tabs: [SavedTab]

  /// The position in ``tabs`` of the selected tab, or `nil` when there was
  /// none.
  public var selectedTabIndex: Int?

  /// How the window's drawers were left, or `nil` in a session saved before
  /// they were kept.
  public var drawers: SavedDrawers?

  public init(tabs: [SavedTab], selectedTabIndex: Int?, drawers: SavedDrawers? = nil) {
    self.tabs = tabs
    self.selectedTabIndex = selectedTabIndex
    self.drawers = drawers
  }
}
