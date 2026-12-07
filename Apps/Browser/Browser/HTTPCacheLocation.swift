import Fetch
import Foundation
import HTTPCache

/// Where the app keeps its HTTP cache: a folder in the app's Caches folder,
/// `Browser/<name>.http-cache`, which the system may empty when it needs
/// space.
struct HTTPCacheLocation {
  /// The data store's name, so a scratch data store has a scratch cache.
  let name: String

  var folder: URL {
    URL.cachesDirectory
      .appending(path: "Browser", directoryHint: .isDirectory)
      .appending(path: "\(name).http-cache", directoryHint: .isDirectory)
  }

  /// A private cache on disk, kept for the app's lifetime.
  func makeCache() -> any HTTPCachePartition {
    PrivateCache(store: DiskCacheStore(folder: folder))
  }
}
