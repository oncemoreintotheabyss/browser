import SwiftUI

/// One button that reloads the page, or stops it while it is loading.
struct ReloadButton: View {
  let viewModel: BrowserTabViewModel

  var body: some View {
    Button(
      viewModel.isLoading ? "Stop" : "Reload",
      systemImage: viewModel.isLoading ? "xmark" : "arrow.clockwise",
      action: viewModel.reloadOrStop
    )
    .keyboardShortcut("r", modifiers: .command)
  }
}
