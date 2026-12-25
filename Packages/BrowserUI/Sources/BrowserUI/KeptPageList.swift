import BrowserData
import Foundation
import SwiftUI

/// The pages in a ``KeptPageLibrary``, such as the likes, newest first, with
/// a search field and, on each page, a menu to rename or delete it. Choosing
/// a page opens it.
struct KeptPageList: View {
  let library: KeptPageLibrary

  /// What the pages are called together, such as "Likes".
  let name: String
  let symbol: String

  /// What the list says when it has no pages.
  let emptyTitle: String
  let open: (URL) -> Void

  @State private var searchText = ""
  @State private var renaming = RenameAlert.Renaming()

  var body: some View {
    let pages = library.pages(matching: searchText)
    List {
      ForEach(pages) { page in
        row(for: page)
      }
      .onDelete { offsets in
        offsets.map { pages[$0] }.forEach(delete)
      }
    }
    .overlay {
      if library.pages.isEmpty {
        ContentUnavailableView(emptyTitle, systemImage: symbol)
      } else if pages.isEmpty {
        ContentUnavailableView.search(text: searchText)
      }
    }
    .searchable(text: $searchText, prompt: "Search \(name)")
    .modifier(RenameAlert(renaming: $renaming, rename: library.rename))
  }

  private func row(for page: BookmarkItem) -> some View {
    Button {
      if let url = page.url {
        open(url)
      }
    } label: {
      BookmarkRow(item: page)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .contextMenu {
      Button("Rename…", systemImage: "pencil") {
        renaming.start(page)
      }
      Divider()
      Button("Delete", systemImage: "trash", role: .destructive) {
        delete(page)
      }
    }
  }

  private func delete(_ page: BookmarkItem) {
    Task { await library.delete(id: page.id) }
  }
}

extension KeptPageList {
  /// The likes.
  static func likes(in model: BrowserModel, open: @escaping (URL) -> Void) -> Self {
    Self(
      library: model.likes, name: "Likes", symbol: PageAction.favorite.symbol,
      emptyTitle: "No Likes", open: open)
  }

  /// The pages to read later. Opening one leaves it in the list.
  static func readLater(in model: BrowserModel, open: @escaping (URL) -> Void) -> Self {
    Self(
      library: model.readLater, name: "Read Later", symbol: PageAction.readLater.symbol,
      emptyTitle: "Nothing to Read Later", open: open)
  }
}
