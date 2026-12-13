import EngineInterface
import SwiftUI

/// One tab: the engine's content view, under a bar of navigation controls
/// on iOS, and the find bar while it shows.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

  var body: some View {
    content
      // A click on the page ends editing the address, and still reaches the
      // page.
      .simultaneousGesture(TapGesture().onEnded(viewModel.leaveAddressBar))
      // At the top of the safe area, below the title bar the page runs under.
      .overlay(alignment: .top) {
        LoadingProgressBar(progress: viewModel.progress, isLoading: viewModel.isLoading)
      }
      // On macOS the suggestions open above the address capsule instead.
      #if os(iOS)
        .overlay(alignment: .top) {
          if !viewModel.visibleSuggestions.isEmpty {
            AddressSuggestionList(viewModel: viewModel)
          }
        }
      #endif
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
        // A clear title bar with only the window's buttons, over the page.
        // The title still names the window in the Window menu.
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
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
        #if os(macOS)
          // Runs up under the clear title bar, which shows the page through
          // it as it is, with no fade or blur.
          .ignoresSafeArea(.container)
          .scrollEdgeEffectHidden(true, for: .top)
        #else
          .ignoresSafeArea(.container, edges: .bottom)
        #endif
    }
  }
}
