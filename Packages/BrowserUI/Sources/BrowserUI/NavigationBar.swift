import EngineInterface
import SwiftUI

/// The row of controls above the page: back and forward, the address bar,
/// reload or stop, and the engine picker when there are engines to pick from.
struct NavigationBar: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

  var body: some View {
    HStack(spacing: 12) {
      HistoryButtons(viewModel: viewModel)
      AddressBar(viewModel: viewModel)
      ReloadButton(viewModel: viewModel)
      // On macOS the View menu switches a tab's engine.
      #if os(iOS)
        if !engineChoices.isEmpty {
          EnginePicker(tab: viewModel, engines: engineChoices)
        }
      #endif
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless)
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity)
  }
}
