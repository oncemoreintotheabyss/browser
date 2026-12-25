import BrowserData
import Foundation
import Observation

/// The drawers of one browser window: which are open, which side each is on,
/// how the tabs drawer lays its tabs out, and which of the page actions
/// still to be built are on. All but the actions are kept between launches,
/// as ``saved``.
@MainActor
@Observable
final class WindowDrawers {
  /// The width and height of a drawer's toggle, a glass circle.
  static let toggleSize: CGFloat = 36

  /// How far a toggle and the address capsule sit from the window's edges.
  static let margin: CGFloat = 12

  var tabsLayout = TabsLayout.iconAndTitle {
    didSet { changed?(saved) }
  }

  /// Whether the drawers have swapped sides: tabs on the right.
  private(set) var isFlipped = false {
    didSet { changed?(saved) }
  }

  private var isTabsDrawerOpen = true {
    didSet { changed?(saved) }
  }

  private var isActionsDrawerOpen = true {
    didSet { changed?(saved) }
  }

  private var actionsOn: Set<PageAction> = []

  /// Called with how the drawers are left each time that changes, for a new
  /// window to start the same way.
  @ObservationIgnored var changed: ((SavedDrawers) -> Void)?

  /// How the drawers are left, as it is saved.
  var saved: SavedDrawers {
    SavedDrawers(
      isTabsDrawerOpen: isTabsDrawerOpen,
      isActionsDrawerOpen: isActionsDrawerOpen,
      isFlipped: isFlipped,
      tabsLayout: tabsLayout.rawValue
    )
  }

  /// Puts the drawers back as they were left. A layout that no longer
  /// exists leaves the one in use.
  func restore(_ saved: SavedDrawers) {
    isTabsDrawerOpen = saved.isTabsDrawerOpen
    isActionsDrawerOpen = saved.isActionsDrawerOpen
    isFlipped = saved.isFlipped
    tabsLayout = TabsLayout(rawValue: saved.tabsLayout) ?? tabsLayout
  }

  /// The drawer on the page's left: tabs, unless flipped.
  var leadingDrawer: Drawer {
    isFlipped ? .actions : .tabs
  }

  /// The drawer on the page's right: actions, unless flipped.
  var trailingDrawer: Drawer {
    isFlipped ? .tabs : .actions
  }

  func isOpen(_ drawer: Drawer) -> Bool {
    switch drawer {
    case .actions: isActionsDrawerOpen
    case .tabs: isTabsDrawerOpen
    }
  }

  /// Slides `drawer` out, or back in.
  func toggle(_ drawer: Drawer) {
    switch drawer {
    case .actions: isActionsDrawerOpen.toggle()
    case .tabs: isTabsDrawerOpen.toggle()
    }
  }

  /// Swaps the drawers' sides.
  func flip() {
    isFlipped.toggle()
  }

  func width(of drawer: Drawer) -> CGFloat {
    switch drawer {
    case .actions: 56
    case .tabs: tabsLayout.drawerWidth
    }
  }

  /// A toggle's distance from the window's side edge: the margin, or less
  /// to center it in an open drawer too narrow for that.
  func toggleInset(for drawer: Drawer) -> CGFloat {
    guard isOpen(drawer) else { return Self.margin }

    return min(Self.margin, (width(of: drawer) - Self.toggleSize) / 2)
  }

  /// How far the address capsule sits from the page's left edge: past the
  /// leading drawer's toggle when that drawer is closed and the toggle
  /// floats over the page.
  var addressCapsuleLeadingInset: CGFloat {
    addressCapsuleInset(beside: leadingDrawer)
  }

  /// How far the address capsule stays from the page's right edge: past the
  /// trailing drawer's toggle when that drawer is closed, so that in a
  /// narrow window the capsule narrows rather than running under it.
  var addressCapsuleTrailingInset: CGFloat {
    addressCapsuleInset(beside: trailingDrawer)
  }

  /// The narrowest the page gets: room for the address capsule at its
  /// narrowest between its insets, so that it never runs under a toggle.
  var minimumPageWidth: CGFloat {
    addressCapsuleLeadingInset + AddressCapsule.minimumWidth + addressCapsuleTrailingInset
  }

  private func addressCapsuleInset(beside drawer: Drawer) -> CGFloat {
    isOpen(drawer) ? Self.margin : Self.margin + Self.toggleSize + 8
  }

  /// The layouts the tabs drawer offers: every one `settings` does not hide.
  static func offeredLayouts(for settings: DrawerSettings) -> [TabsLayout] {
    TabsLayout.allCases.filter { !settings.hiddenTabLayouts.contains($0.rawValue) }
  }

  /// The actions drawer's groups with only the actions `settings` does not
  /// hide, and no empty groups.
  static func shownActionGroups(for settings: DrawerSettings) -> [[PageAction]] {
    PageAction.groups
      .map { group in group.filter { !settings.hiddenPageActions.contains($0.rawValue) } }
      .filter { !$0.isEmpty }
  }

  /// Switches to the first of `layouts` when the layout in use is not one
  /// of them, as when Settings hides it.
  func keepLayout(in layouts: [TabsLayout]) {
    guard !layouts.contains(tabsLayout), let first = layouts.first else { return }

    tabsLayout = first
  }

  func isOn(_ action: PageAction) -> Bool {
    actionsOn.contains(action)
  }

  /// Switches `action` on or off.
  func toggle(_ action: PageAction) {
    if actionsOn.contains(action) {
      actionsOn.remove(action)
    } else {
      actionsOn.insert(action)
    }
  }
}
