/// How a browser window's drawers were left: which were open, which side
/// each was on, and how the tabs were laid out.
public struct SavedDrawers: Codable, Equatable, Sendable {
  public var isTabsDrawerOpen: Bool

  public var isActionsDrawerOpen: Bool

  /// Whether the drawers had swapped sides.
  public var isFlipped: Bool

  /// The tabs drawer's layout, named by the identifier the interface gives
  /// it, as in ``DrawerSettings/hiddenTabLayouts``.
  public var tabsLayout: String

  public init(
    isTabsDrawerOpen: Bool, isActionsDrawerOpen: Bool, isFlipped: Bool, tabsLayout: String
  ) {
    self.isTabsDrawerOpen = isTabsDrawerOpen
    self.isActionsDrawerOpen = isActionsDrawerOpen
    self.isFlipped = isFlipped
    self.tabsLayout = tabsLayout
  }
}
