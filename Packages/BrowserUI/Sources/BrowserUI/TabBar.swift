import SwiftUI

/// The row of the window's tabs, with the button that opens another.
struct TabBar: View {
  let viewModel: BrowserWindowViewModel

  var body: some View {
    HStack(spacing: 8) {
      ScrollView(.horizontal) {
        HStack(spacing: 4) {
          ForEach(viewModel.tabs) { tab in
            TabBarItem(
              tab: tab,
              isSelected: tab.id == viewModel.selectedTab?.id,
              // Only a tab off the default engine is labelled with its engine.
              showsEngineName: viewModel.offersEngineChoice
                && tab.engineIdentifier != viewModel.engines.first?.identifier,
              select: { viewModel.selectTab(id: tab.id) },
              close: { viewModel.closeTab(id: tab.id) }
            )
          }
        }
      }
      .scrollIndicators(.hidden)
      // On macOS the new tab button is in the toolbar, and bookmarks, history,
      // and downloads are in the menu bar.
      #if os(iOS)
        NewTabButton(viewModel: viewModel)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderless)
        BrowserMenuButton(viewModel: viewModel)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderless)
      #endif
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity)
  }
}
