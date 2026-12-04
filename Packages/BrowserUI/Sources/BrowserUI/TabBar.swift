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
              showsEngineName: viewModel.offersEngineChoice,
              select: { viewModel.selectTab(id: tab.id) },
              close: { viewModel.closeTab(id: tab.id) }
            )
          }
        }
      }
      .scrollIndicators(.hidden)
      NewTabButton(viewModel: viewModel)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
      BrowserMenuButton(viewModel: viewModel)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }
    .padding(.horizontal, 12)
    .padding(.top, 8)
    .frame(maxWidth: .infinity)
  }
}
