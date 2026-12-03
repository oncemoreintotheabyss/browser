import SwiftUI

/// The back and forward buttons.
struct HistoryButtons: View {
  let viewModel: BrowserTabViewModel

  var body: some View {
    ControlGroup {
      Button("Back", systemImage: "chevron.backward", action: viewModel.goBack)
        .disabled(!viewModel.canGoBack)
        .keyboardShortcut("[", modifiers: .command)
      Button("Forward", systemImage: "chevron.forward", action: viewModel.goForward)
        .disabled(!viewModel.canGoForward)
        .keyboardShortcut("]", modifiers: .command)
    }
  }
}
