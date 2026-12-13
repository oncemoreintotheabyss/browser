import Foundation
import Observation

/// The drawers of one browser window: which are open, which side each is on,
/// how the tabs drawer lays its tabs out, and which page actions are on.
/// Kept for as long as the window is open, not between launches.
@MainActor
@Observable
final class WindowDrawers {
  /// The width and height of a drawer's toggle, a glass circle.
  static let toggleSize: CGFloat = 36

  /// How far a toggle and the address capsule sit from the window's edges.
  static let margin: CGFloat = 12

  var tabsLayout = TabsLayout.iconAndTitle

  /// Whether the drawers have swapped sides: tabs on the right.
  private(set) var isFlipped = false

  private var isTabsDrawerOpen = true
  private var isActionsDrawerOpen = true
  private var actionsOn: Set<PageAction> = []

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
  var addressCapsuleInset: CGFloat {
    isOpen(leadingDrawer) ? Self.margin : Self.margin + Self.toggleSize + 8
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
