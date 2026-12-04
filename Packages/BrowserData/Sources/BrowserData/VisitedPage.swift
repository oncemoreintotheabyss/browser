public import Foundation

/// A page in history, with all of its visits summed up: what the address bar
/// suggests and what a list of most visited pages shows.
public struct VisitedPage: Hashable, Identifiable, Sendable {
  public let url: URL

  /// The page's most recent title. Empty when it has never had one.
  public let title: String

  public let visitCount: Int

  public let lastVisitedAt: Date

  public init(url: URL, title: String, visitCount: Int, lastVisitedAt: Date) {
    self.url = url
    self.title = title
    self.visitCount = visitCount
    self.lastVisitedAt = lastVisitedAt
  }

  public var id: URL {
    url
  }
}
