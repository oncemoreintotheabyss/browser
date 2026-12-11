import EngineInterface
import SwiftUI

/// One tab: the engine's content view under a bar of navigation controls,
/// and the find bar while it shows.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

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
          NavigationBar(viewModel: viewModel, engineChoices: engineChoices)
          if viewModel.findBar.isShown {
            FindBarView(viewModel: viewModel)
          }
        }
      }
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
