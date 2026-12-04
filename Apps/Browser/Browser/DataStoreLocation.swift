import BrowserData
import Foundation
import os

/// Where the app keeps its store: one SQLite file in a `Browser` folder in
/// the app's Application Support folder, which the sandbox places inside the
/// app's container.
struct DataStoreLocation {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.Browser",
    category: "DataStore"
  )

  let name: String

  var url: URL {
    URL.applicationSupportDirectory
      .appending(path: "Browser", directoryHint: .isDirectory)
      .appending(path: "\(name).sqlite")
  }

  /// Opens the store. A file that cannot be opened (one written by a newer
  /// version, say) is left as it is, and the app runs on a store in memory
  /// rather than not at all.
  func makeStore() -> any BrowserDataStore {
    do {
      return try SQLiteBrowserDataStore(url: url)
    } catch {
      let path = url.path(percentEncoded: false)
      Self.logger.error(
        "Cannot open the store at \(path, privacy: .public): \(error, privacy: .public)")
      return InMemoryBrowserDataStore()
    }
  }
}
