/// A bookmark or folder with everything inside it: one branch of the tree a
/// bookmarks menu or list shows.
public struct BookmarkNode: Hashable, Identifiable, Sendable {
  public let item: BookmarkItem

  /// The items in a folder, in order. Empty for a bookmark.
  public let children: [BookmarkNode]

  public init(item: BookmarkItem, children: [BookmarkNode]) {
    self.item = item
    self.children = children
  }

  public var id: BookmarkItem.ID {
    item.id
  }

  /// Builds the tree from every item, given in order within each folder.
  static func tree(of items: [BookmarkItem]) -> [BookmarkNode] {
    let itemsByFolder = Dictionary(grouping: items, by: \.folderID)

    func nodes(in folderID: BookmarkItem.ID?) -> [BookmarkNode] {
      (itemsByFolder[folderID] ?? []).map { item in
        BookmarkNode(item: item, children: item.isFolder ? nodes(in: item.id) : [])
      }
    }

    return nodes(in: nil)
  }
}
