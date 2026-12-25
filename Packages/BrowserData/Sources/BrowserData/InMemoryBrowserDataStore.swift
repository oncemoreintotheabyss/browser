public import Foundation

/// A store that keeps everything in memory and forgets it when released.
///
/// It behaves as ``SQLiteBrowserDataStore`` does, and is here for tests of
/// code that uses a store, and for anything that must leave nothing behind.
public actor InMemoryBrowserDataStore: BrowserDataStore {
  /// One page in history and what is known about it.
  struct PageRecord {
    var title: String
    var visitCount: Int
    var lastVisitedAt: Date
  }

  /// One visit, pointing at its page by URL.
  struct VisitRecord {
    let id: Int64
    let url: URL
    let visitedAt: Date
  }

  var pages: [URL: PageRecord] = [:]

  /// Visits in the order they were recorded.
  var visits: [VisitRecord] = []

  var nextVisitID: Int64 = 1

  var bookmarkItemsByID: [BookmarkItem.ID: BookmarkItem] = [:]

  /// The identifiers of each folder's items in order; `nil` is the top level.
  var bookmarkOrder: [BookmarkItem.ID?: [BookmarkItem.ID]] = [:]

  var session: SavedSession?

  var settings: BrowserSettings?

  /// Site icons by `SiteKey`.
  var icons: [String: Data] = [:]

  /// Zoom levels by `SiteKey`.
  var zoomLevels: [String: Double] = [:]

  /// The page actions that are on, by page.
  var actionsByPage: [URL: Set<String>] = [:]

  /// Ended downloads, newest first.
  var downloadRecords: [DownloadRecord] = []

  public init() {}
}
