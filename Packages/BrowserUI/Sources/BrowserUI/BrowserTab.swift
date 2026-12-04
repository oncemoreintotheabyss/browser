import EngineInterface
import SwiftUI

/// One tab: the engine's content view under a bar of navigation controls.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

  var body: some View {
    content
      .overlay(alignment: .top) {
        LoadingProgressBar(progress: viewModel.progress, isLoading: viewModel.isLoading)
      }
      .overlay(alignment: .top) {
        if !viewModel.visibleSuggestions.isEmpty {
          AddressSuggestionList(viewModel: viewModel)
        }
      }
      .safeAreaBar(edge: .top) {
        NavigationBar(viewModel: viewModel, engineChoices: engineChoices)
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
