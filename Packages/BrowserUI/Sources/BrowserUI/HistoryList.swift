import BrowserData
import Foundation
import SwiftUI

/// The history, newest first, with a search field, a way to delete one
/// visit, and a menu to clear a stretch of time. Choosing a visit opens it.
struct HistoryList: View {
  @State private var viewModel: HistoryListViewModel
  private let open: (URL) -> Void

  init(store: any HistoryStore, open: @escaping (URL) -> Void) {
    _viewModel = State(initialValue: HistoryListViewModel(store: store))
    self.open = open
  }

  var body: some View {
    List {
      ForEach(viewModel.visits) { visit in
        Button {
          open(visit.url)
        } label: {
          HistoryRow(visit: visit)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu {
          Button("Delete", systemImage: "trash", role: .destructive) {
            delete(visit)
          }
        }
      }
      .onDelete { offsets in
        offsets.map { viewModel.visits[$0] }.forEach(delete)
      }
    }
    .overlay {
      if viewModel.visits.isEmpty {
        if viewModel.searchText.isEmpty {
          ContentUnavailableView("No History", systemImage: "clock")
        } else {
          ContentUnavailableView.search(text: viewModel.searchText)
        }
      }
    }
    .searchable(text: $viewModel.searchText, prompt: "Search History")
    .task(id: viewModel.searchText) {
      try? await Task.sleep(for: .milliseconds(150))
      await viewModel.refresh()
    }
    .toolbar {
      Menu("Clear History", systemImage: "trash") {
        ForEach(HistoryListViewModel.ClearRange.allCases) { range in
          Button(range.title) {
            Task { await viewModel.clear(range) }
          }
        }
      }
    }
  }

  private func delete(_ visit: HistoryVisit) {
    Task { await viewModel.delete(visit) }
  }
}
