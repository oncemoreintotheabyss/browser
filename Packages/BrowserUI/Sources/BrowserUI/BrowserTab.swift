import EngineInterface
import SwiftUI

/// One tab: the engine's content view under a bar of navigation controls,
/// and the find bar while it shows.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

  /// Opens a new tab in the window.
  let openTab: () -> Void

  var body: some View {
    content
      // A click on the page ends editing the address, and still reaches the
      // page.
      .simultaneousGesture(TapGesture().onEnded(viewModel.leaveAddressBar))
      .overlay(alignment: .top) {
        LoadingProgressBar(progress: viewModel.progress, isLoading: viewModel.isLoading)
      }
      .overlay(alignment: .top) {
        if !viewModel.visibleSuggestions.isEmpty {
          AddressSuggestionList(viewModel: viewModel)
        }
      }
      .safeAreaBar(edge: .top) {
        VStack(spacing: 0) {
          #if os(iOS)
            NavigationBar(viewModel: viewModel, engineChoices: engineChoices)
          #endif
          if viewModel.findBar.isShown {
            FindBarView(viewModel: viewModel)
          }
        }
      }
      #if os(macOS)
        // The navigation controls are the window's toolbar, in its title bar.
        .toolbar {
          ToolbarItemGroup(placement: .navigation) {
            HistoryButtons(viewModel: viewModel)
          }
          ToolbarItem(placement: .principal) {
            AddressBar(viewModel: viewModel)
              .frame(minWidth: 240, idealWidth: 800, maxWidth: .infinity)
          }
          ToolbarItemGroup(placement: .primaryAction) {
            ReloadButton(viewModel: viewModel)
            Button("New Tab", systemImage: "plus", action: openTab)
          }
        }
        // The address bar shows where the tab is; the title would repeat it.
        .toolbar(removing: .title)
      #endif
      .navigationTitle(viewModel.title)
  }

  /// The page, or the reason there is no page to show.
  @ViewBuilder private var content: some View {
    if let failure = viewModel.navigationFailure {
      NavigationFailureView(failure: failure, retry: viewModel.retryFailedNavigation)
    } else {
      viewModel.content
        .ignoresSafeArea(.container, edges: .bottom)
    }
  }
}
