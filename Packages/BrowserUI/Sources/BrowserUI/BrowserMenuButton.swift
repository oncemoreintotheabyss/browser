import SwiftUI

/// A menu at the end of the tab bar for bookmarks, likes, pages to read
/// later, history, downloads, and, on iOS, where there is no settings
/// window, the settings. On macOS all but the settings are windows of their
/// own; elsewhere they are sheets.
struct BrowserMenuButton: View {
  let viewModel: BrowserWindowViewModel

  @Environment(\.openWindow) private var openWindow

  var body: some View {
    Menu(
      "Bookmarks, Likes, Read Later, History, Downloads, and Settings",
      systemImage: "ellipsis.circle"
    ) {
      Button("Bookmarks", systemImage: "bookmark", action: showBookmarks)
      Button("Likes", systemImage: "heart", action: showLikes)
      Button("Read Later", systemImage: "bell", action: showReadLater)
      Button("History", systemImage: "clock", action: showHistory)
      Button("Downloads", systemImage: "arrow.down.circle", action: showDownloads)
      #if os(iOS)
        Button("Settings", systemImage: "gear") {
          viewModel.presentedSheet = .settings
        }
      #endif
    }
    .menuIndicator(.hidden)
    .fixedSize()
  }

  private func showBookmarks() {
    #if os(macOS)
      openWindow(id: BookmarksWindow.sceneID)
    #else
      viewModel.presentedSheet = .bookmarks
    #endif
  }

  private func showDownloads() {
    #if os(macOS)
      openWindow(id: DownloadsWindow.sceneID)
    #else
      viewModel.presentedSheet = .downloads
    #endif
  }

  private func showHistory() {
    #if os(macOS)
      openWindow(id: HistoryWindow.sceneID)
    #else
      viewModel.presentedSheet = .history
    #endif
  }

  private func showLikes() {
    #if os(macOS)
      openWindow(id: LikesWindow.sceneID)
    #else
      viewModel.presentedSheet = .likes
    #endif
  }

  private func showReadLater() {
    #if os(macOS)
      openWindow(id: ReadLaterWindow.sceneID)
    #else
      viewModel.presentedSheet = .readLater
    #endif
  }
}
