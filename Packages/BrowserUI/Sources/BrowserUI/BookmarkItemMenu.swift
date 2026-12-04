import BrowserData
import SwiftUI

/// What can be done to one bookmark or folder: rename it, move it to the
/// top level or into a folder, or delete it.
struct BookmarkItemMenu: View {
  let item: BookmarkItem
  let library: BookmarkLibrary
  let rename: () -> Void

  var body: some View {
    Button("Rename…", systemImage: "pencil", action: rename)
    Menu("Move To", systemImage: "folder") {
      Button("Top Level") {
        move(to: nil)
      }
      .disabled(item.folderID == nil)
      ForEach(library.folders.filter { $0.id != item.id }) { folder in
        Button(folder.title) {
          move(to: folder.id)
        }
        .disabled(item.folderID == folder.id)
      }
    }
    Divider()
    Button("Delete", systemImage: "trash", role: .destructive) {
      Task { await library.delete(id: item.id) }
    }
  }

  private func move(to folderID: BookmarkItem.ID?) {
    Task { await library.move(id: item.id, to: folderID, at: nil) }
  }
}
