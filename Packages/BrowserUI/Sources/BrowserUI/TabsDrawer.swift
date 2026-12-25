import BrowserData
import SwiftUI

/// The window's tabs, stacked down a drawer beside the page, in one of the
/// layouts Settings offers, with the layout switcher at the top. A click
/// selects a tab, dragging moves it among the others, and its close button
/// or its context menu closes it.
struct TabsDrawer: View {
  let window: BrowserWindowViewModel
  let settings: DrawerSettings

  var body: some View {
    let drawers = window.drawers
    let layouts = WindowDrawers.offeredLayouts(for: settings)
    VStack(spacing: 0) {
      // Nothing to switch between with only one layout.
      if layouts.count > 1 {
        TabsLayoutSwitcher(drawers: drawers, layouts: layouts)
          .padding(.horizontal, 4)
          .padding(.vertical, 6)
      }
      ScrollViewReader { scroller in
        tabs
          .onAppear { showSelectedTab(with: scroller) }
          .onChange(of: window.selectedTab?.id) {
            withAnimation(.spring(duration: 0.2)) { showSelectedTab(with: scroller) }
          }
          .onChange(of: drawers.tabsLayout) {
            // In a task, so that it comes after the tabs have moved.
            Task { showSelectedTab(with: scroller) }
          }
      }
    }
    .onChange(of: layouts, initial: true) {
      drawers.keepLayout(in: layouts)
    }
  }

  private var tabs: some View {
    let layout = window.drawers.tabsLayout
    return ScrollView {
      VStack(spacing: layout.spacing) {
        ForEach(window.tabs) { tab in
          cell(for: tab, layout: layout)
        }
        .reorderable()
      }
      .reorderContainer(for: BrowserTabViewModel.self, move: move)
      .padding(.horizontal, 8)
    }
    .scrollIndicators(.never)
    // Margins rather than padding, since a tab scrolled to stays inside
    // them. The bottom one is clear of the drawer's toggle, which floats
    // over that corner.
    .contentMargins(.top, 8, for: .scrollContent)
    .contentMargins(
      .bottom, WindowDrawers.toggleSize + WindowDrawers.margin + 8, for: .scrollContent)
  }

  /// Scrolls as little as shows the whole of the selected tab, which is not
  /// at all when it is in view.
  private func showSelectedTab(with scroller: ScrollViewProxy) {
    guard let id = window.selectedTab?.id else { return }

    scroller.scrollTo(id)
  }

  /// Moves the tab that was dragged to where it was dropped.
  private func move(
    _ difference: ReorderDifference<
      BrowserTabViewModel.ID, ReorderableSingleCollectionIdentifier
    >
  ) {
    let nextID: BrowserTabViewModel.ID? =
      switch difference.destination.position {
      case .before(let id): id
      case .end: nil
      }
    for id in difference.sources {
      window.moveTab(id: id, before: nextID)
    }
  }

  private func cell(for tab: BrowserTabViewModel, layout: TabsLayout) -> some View {
    TabCell(
      tab: tab,
      layout: layout,
      isSelected: tab.id == window.selectedTab?.id,
      showsEngineName: window.offersEngineChoice
        && tab.engineIdentifier != window.engines.first?.identifier,
      settings: settings,
      close: { window.closeTab(id: tab.id) }
    )
    .onTapGesture { window.selectTab(id: tab.id) }
    .contextMenu {
      Button("Close Tab") { window.closeTab(id: tab.id) }
    }
  }
}
