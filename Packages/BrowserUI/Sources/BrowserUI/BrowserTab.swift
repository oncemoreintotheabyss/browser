import SwiftUI

/// One tab: the engine's content view under a bar of navigation controls.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  var body: some View {
    content
      .overlay(alignment: .top) {
        LoadingProgressBar(progress: viewModel.progress, isLoading: viewModel.isLoading)
      }
      .safeAreaBar(edge: .top) {
        NavigationBar(viewModel: viewModel)
      }
      .navigationTitle(viewModel.title)
      .focusedSceneValue(viewModel)
  }

  /// The page, or the reason there is no page to show.
  @ViewBuilder private var content: some View {
    if let failure = viewModel.navigationFailure {
      NavigationFailureView(failure: failure, retry: viewModel.retryFailedNavigation)
    } else {
      viewModel.content
    }
  }
}
