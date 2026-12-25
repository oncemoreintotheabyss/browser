public import Foundation

/// A bookmark or a folder of bookmarks.
public struct BookmarkItem: Hashable, Identifiable, Sendable {
  /// What the item is.
  public enum Kind: Hashable, Sendable {
    /// A folder, which holds other items in order.
    case folder

    /// A bookmark of a page.
    case bookmark(URL)
  }

  public let id: UUID

  public let kind: Kind

  /// Why the page was kept. Always `.bookmark` for a folder, since only those
  /// go in folders.
  public let type: BookmarkType

  public internal(set) var title: String

  /// The folder the item is in, or `nil` at the top level.
  public internal(set) var folderID: UUID?

  /// When the item was added, or `nil` when it is from before that was
  /// recorded.
  public let addedAt: Date?

  public init(
    id: UUID,
    kind: Kind,
    type: BookmarkType = .bookmark,
    title: String,
    folderID: UUID?,
    addedAt: Date? = nil
  ) {
    self.id = id
    self.kind = kind
    self.type = type
    self.title = title
    self.folderID = folderID
    self.addedAt = addedAt
  }

  /// The bookmarked page, or `nil` for a folder.
  public var url: URL? {
    guard case .bookmark(let url) = kind else { return nil }

    return url
  }

  public var isFolder: Bool {
    kind == .folder
  }
}
