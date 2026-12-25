import Foundation
import SwiftUI

/// The sheet with the bookmarks, the likes, the pages to read later, and the
/// history, one at a time, switched by a picker above the list. Opening a
/// page from it shows the page and closes the sheet.
struct LibrarySheet: View {
  /// The lists the sheet can show, in the picker's order.
  enum Section: String, CaseIterable, Identifiable {
    case bookmarks = "Bookmarks"
    case likes = "Likes"
    case readLater = "Read Later"
    case history = "History"

    var id: Self {
      self
    }
  }

  let model: BrowserModel
  let window: BrowserWindowViewModel

  @State var section: Section

  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Group {
        switch section {
        case .bookmarks: BookmarkList(library: model.bookmarks, open: open)
        case .history: HistoryList(store: model.store, open: open)
        case .likes: KeptPageList.likes(in: model, open: open)
        case .readLater: KeptPageList.readLater(in: model, open: open)
        }
      }
      .safeAreaInset(edge: .top) {
        Picker("Show", selection: $section) {
          ForEach(Section.allCases) { section in
            Text(section.rawValue).tag(section)
          }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        // As wide as there is room for, since four names do not all fit at
        // their full width on a narrow iPhone.
        .frame(maxWidth: 480)
        .padding(.horizontal)
        .padding(.top, 8)
      }
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { dismiss() }
        }
      }
    }
    .frame(minWidth: 480, idealWidth: 560, minHeight: 320, idealHeight: 440)
  }

  private func open(_ url: URL) {
    window.show(url)
    dismiss()
  }
}
