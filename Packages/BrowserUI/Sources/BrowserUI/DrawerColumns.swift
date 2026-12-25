import BrowserData
import SwiftUI

/// The macOS window's layout: the page between its two drawers, as columns
/// (like Music or Passwords), each drawer taking its own width beside the
/// page rather than covering it. The address capsule floats over the
/// page's bottom-left corner, and each drawer's toggle sits in the window's
/// bottom corner on its side.
struct DrawerColumns<Page: View>: View {
  let window: BrowserWindowViewModel
  let actions: PageActions

  /// What the drawers offer and how they draw it.
  let settings: DrawerSettings

  @ViewBuilder let page: Page

  var body: some View {
    let drawers = window.drawers
    HStack(spacing: 0) {
      column(drawers.leadingDrawer, edge: .leading)
      page
        .overlay(alignment: .bottomLeading) { addressCapsule }
        // So the window cannot get too narrow for the capsule between the
        // drawers' toggles.
        .frame(minWidth: drawers.minimumPageWidth)
      column(drawers.trailingDrawer, edge: .trailing)
    }
    .animation(.spring(duration: 0.2), value: drawers.isOpen(.tabs))
    .animation(.spring(duration: 0.2), value: drawers.isOpen(.actions))
    .animation(.spring(duration: 0.3), value: drawers.tabsLayout)
    .animation(.spring(duration: 0.3), value: drawers.isFlipped)
    .overlay(alignment: .bottomLeading) {
      DrawerToggle(drawer: drawers.leadingDrawer, edge: .leading, drawers: drawers)
        .padding(.leading, drawers.toggleInset(for: drawers.leadingDrawer))
        .padding(.bottom, WindowDrawers.margin)
    }
    .overlay(alignment: .bottomTrailing) {
      DrawerToggle(drawer: drawers.trailingDrawer, edge: .trailing, drawers: drawers)
        .padding(.trailing, drawers.toggleInset(for: drawers.trailingDrawer))
        .padding(.bottom, WindowDrawers.margin)
    }
  }

  /// The selected tab's address capsule, with its suggestions above it.
  @ViewBuilder private var addressCapsule: some View {
    if let tab = window.selectedTab {
      VStack(alignment: .leading, spacing: 8) {
        if !tab.visibleSuggestions.isEmpty {
          AddressSuggestionList(viewModel: tab)
            .frame(maxWidth: 480)
        }
        AddressCapsule(tab: tab, window: window)
      }
      // A fresh capsule for each tab, so focus and selection stay with it.
      .id(tab.id)
      .padding(.leading, window.drawers.addressCapsuleLeadingInset)
      .padding(.trailing, window.drawers.addressCapsuleTrailingInset)
      .padding(.bottom, WindowDrawers.margin)
    }
  }

  /// `drawer`, when it is open, sliding in from `edge`. Only the leading
  /// drawer clears the window's buttons; the trailing drawer's content
  /// starts at the top of the window.
  @ViewBuilder
  private func column(_ drawer: Drawer, edge: Edge) -> some View {
    let drawers = window.drawers
    if drawers.isOpen(drawer) {
      Group {
        switch drawer {
        case .actions: ActionsDrawer(actions: actions, settings: settings)
        case .tabs: TabsDrawer(window: window, settings: settings)
        }
      }
      .padding(.top, edge == .trailing ? 4 : 0)
      .ignoresSafeArea(edges: edge == .trailing ? .top : [])
      .frame(width: drawers.width(of: drawer))
      .background(.background, ignoresSafeAreaEdges: .all)
      .transition(.move(edge: edge))
    }
  }
}
