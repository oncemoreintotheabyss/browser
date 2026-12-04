import SwiftUI

/// One tab: the engine's content view under a toolbar of navigation controls.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  var body: some View {
    content
      .overlay(alignment: .top) {
        LoadingProgressBar(progress: viewModel.progress, isLoading: viewModel.isLoading)
      }
      .navigationTitle(viewModel.title)
      .toolbar {
        ToolbarItemGroup(placement: .navigation) {
          HistoryButtons(viewModel: viewModel)
        }
        ToolbarItem(placement: .principal) {
          AddressBar(viewModel: viewModel)
        }
        ToolbarItem(placement: .primaryAction) {
          ReloadButton(viewModel: viewModel)
        }
      }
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
