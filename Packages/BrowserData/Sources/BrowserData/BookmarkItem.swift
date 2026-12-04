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

  public let title: String

  /// The folder the item is in, or `nil` at the top level.
  public let folderID: UUID?

  public init(id: UUID, kind: Kind, title: String, folderID: UUID?) {
    self.id = id
    self.kind = kind
    self.title = title
    self.folderID = folderID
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
