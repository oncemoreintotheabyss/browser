import Foundation

/// Something a tab's history should be told.
enum HistoryChange: Equatable {
  /// The tab finished showing a page.
  case visit(url: URL, title: String)

  /// The page last recorded got a new title.
  case title(String, url: URL)
}
