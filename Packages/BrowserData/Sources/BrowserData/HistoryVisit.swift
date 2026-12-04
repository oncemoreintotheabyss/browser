public import Foundation

/// One time a page was visited.
public struct HistoryVisit: Hashable, Identifiable, Sendable {
  /// Assigned by the store when the visit is recorded.
  public let id: Int64

  public let url: URL

  /// The page's most recent title, which may have arrived after the visit.
  /// Empty when the page has never had one.
  public let title: String

  public let visitedAt: Date

  public init(id: Int64, url: URL, title: String, visitedAt: Date) {
    self.id = id
    self.url = url
    self.title = title
    self.visitedAt = visitedAt
  }
}
