public import Foundation

/// Where visited pages are remembered.
///
/// Text matching is case-insensitive and finds the text anywhere in a page's
/// title or URL. Results are newest first unless a method says otherwise.
public protocol HistoryStore: Sendable {
  /// Remembers that `url` was visited at `date`. A non-empty `title` becomes
  /// the page's title; an empty one keeps the title the page already had.
  @discardableResult
  func recordVisit(url: URL, title: String, at date: Date) async throws -> HistoryVisit

  /// Gives a page in history a new title, as when the title arrives after
  /// the visit was recorded. Does nothing for a page not in history.
  func updateTitle(_ title: String, for url: URL) async throws

  /// The most recent visits.
  func recentVisits(limit: Int) async throws -> [HistoryVisit]

  /// The most recent visits to pages whose title or URL contains `text`.
  func visits(matching text: String, limit: Int) async throws -> [HistoryVisit]

  /// The pages visited most often, most visits first.
  func mostVisitedPages(limit: Int) async throws -> [VisitedPage]

  /// Pages for the address bar to suggest as `text` is typed. Pages whose
  /// address starts with the text (ignoring the scheme and `www.`) come
  /// first, then the other pages whose title or URL contains it; each group
  /// is ordered by visit count, then by how recently it was visited.
  func suggestedPages(matching text: String, limit: Int) async throws -> [VisitedPage]

  /// Forgets one visit. A page left with no visits is forgotten too.
  func deleteVisit(id: HistoryVisit.ID) async throws

  /// Forgets every visit made in `range`.
  func deleteVisits(in range: Range<Date>) async throws

  /// Forgets all history.
  func deleteAllVisits() async throws
}
