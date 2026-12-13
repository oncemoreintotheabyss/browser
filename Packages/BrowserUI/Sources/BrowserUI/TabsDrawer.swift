import SwiftUI

/// The window's tabs, stacked down a drawer beside the page, with the
/// layout switcher at the top. A click selects a tab; its context menu
/// closes it.
struct TabsDrawer: View {
  let window: BrowserWindowViewModel

  var body: some View {
    let drawers = window.drawers
    let layouts = TabsLayout.offered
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
        }
        .padding(8)
      }
      .scrollIndicators(.never)
    }
  }

  private func cell(for tab: BrowserTabViewModel, layout: TabsLayout) -> some View {
    TabCell(
      tab: tab,
      layout: layout,
      isSelected: tab.id == window.selectedTab?.id,
      showsEngineName: window.offersEngineChoice
        && tab.engineIdentifier != window.engines.first?.identifier
    )
    .onTapGesture { window.selectTab(id: tab.id) }
    .contextMenu {
      Button("Close Tab") { window.closeTab(id: tab.id) }
    }
  }
}
