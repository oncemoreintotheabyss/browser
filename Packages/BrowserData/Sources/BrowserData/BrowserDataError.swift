public import Foundation

/// A request a store cannot carry out because of what is in it.
public enum BrowserDataError: Error, Equatable, Sendable {
  /// There is no bookmark or folder with this identifier.
  case bookmarkItemNotFound(UUID)

  /// The item with this identifier is a bookmark, so nothing can go in it.
  case notAFolder(UUID)

  /// A folder cannot be moved into itself or into a folder inside it.
  case folderMovedIntoItself(UUID)

  /// The item with this identifier is a like or a page to read later, which
  /// have no folder or place to move to.
  case notKeptInFolders(UUID)
}
