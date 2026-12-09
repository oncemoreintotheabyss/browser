import SwiftUI

/// The downloads as a list, with a button to clear the ones that are done.
struct DownloadListView: View {
  let list: DownloadList

  var body: some View {
    List(list.downloads, id: \.identity) { download in
      DownloadRow(download: download)
    }
    .overlay {
      if list.downloads.isEmpty {
        ContentUnavailableView("No Downloads", systemImage: "arrow.down.circle")
      }
    }
    .toolbar {
      Button("Clear", systemImage: "trash", action: list.clear)
        .disabled(list.downloads.allSatisfy { $0.state == .inProgress })
    }
  }
}
