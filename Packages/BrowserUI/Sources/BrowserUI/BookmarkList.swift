import BrowserData
import Foundation
import SwiftUI

/// The bookmarks as a tree of folders, with a search field and, on each
/// item, a menu to rename, move, or delete it. Choosing a bookmark opens it.
struct BookmarkList: View {
  let library: BookmarkLibrary
  let open: (URL) -> Void

  @State private var searchText = ""
  @State private var itemBeingRenamed: BookmarkItem?
  @State private var newTitle = ""

  var body: some View {
    Group {
      if searchText.isEmpty {
        List(library.tree, children: \.outlineChildren) { node in
          row(for: node.item)
        }
      } else {
        List(library.bookmarks(matching: searchText)) { item in
          row(for: item)
        }
      }
    }
    .overlay {
      if library.tree.isEmpty {
        ContentUnavailableView("No Bookmarks", systemImage: "bookmark")
      } else if !searchText.isEmpty, library.bookmarks(matching: searchText).isEmpty {
        ContentUnavailableView.search(text: searchText)
      }
    }
    .searchable(text: $searchText, prompt: "Search Bookmarks")
    .toolbar {
      Button("New Folder", systemImage: "folder.badge.plus") {
        Task { await library.addFolder(title: "New Folder", in: nil) }
      }
    }
    .alert("Rename", isPresented: isRenaming) {
      TextField("Name", text: $newTitle)
      Button("Rename", action: rename)
      Button("Cancel", role: .cancel) {}
    }
  }

  private func row(for item: BookmarkItem) -> some View {
    Button {
      if let url = item.url {
        open(url)
      }
    } label: {
      BookmarkRow(item: item)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .contextMenu {
      BookmarkItemMenu(item: item, library: library) {
        newTitle = item.title
        itemBeingRenamed = item
      }
    }
  }

  private var isRenaming: Binding<Bool> {
    Binding {
      itemBeingRenamed != nil
    } set: { isPresented in
      if !isPresented {
        itemBeingRenamed = nil
      }
    }
  }

  private func rename() {
    guard let item = itemBeingRenamed else { return }

    let title = newTitle
    Task { await library.rename(id: item.id, to: title) }
  }
}

extension BookmarkNode {
  /// The node's children for an outline: `nil` for a bookmark, so that only
  /// folders can be expanded.
  var outlineChildren: [BookmarkNode]? {
    item.isFolder ? children : nil
  }
}
