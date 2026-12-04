import SwiftUI

/// A menu at the end of the tab bar for the sheets a window can show:
/// bookmarks, history, and, on iOS, where there is no settings window, the
/// settings.
struct BrowserMenuButton: View {
  let viewModel: BrowserWindowViewModel

  var body: some View {
    Menu("Bookmarks, History, and Settings", systemImage: "ellipsis.circle") {
      Button("Bookmarks", systemImage: "bookmark") {
        viewModel.presentedSheet = .bookmarks
      }
      Button("History", systemImage: "clock") {
        viewModel.presentedSheet = .history
      }
      #if os(iOS)
        Button("Settings", systemImage: "gear") {
          viewModel.presentedSheet = .settings
        }
      #endif
    }
    .menuIndicator(.hidden)
    .fixedSize()
  }
}
