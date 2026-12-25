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
      ScrollView {
        VStack(spacing: drawers.tabsLayout.spacing) {
          ForEach(window.tabs) { tab in
            cell(for: tab, layout: drawers.tabsLayout)
          }
          .reorderable()
        }
        .reorderContainer(for: BrowserTabViewModel.self, move: move)
        .padding(8)
      }
      .scrollIndicators(.never)
    }
    .onChange(of: layouts, initial: true) {
      drawers.keepLayout(in: layouts)
    }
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
