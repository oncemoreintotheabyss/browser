import Foundation
import WebSecurity
import os

/// Where the app keeps its Known HSTS Hosts: one SQLite file beside the data
/// store, `Browser/<name>.hsts.sqlite` in the app's Application Support folder.
struct HSTSStoreLocation {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.Browser",
    category: "HSTSStore"
  )

  /// The data store's name, so a scratch data store has scratch HSTS hosts.
  let name: String

  var url: URL {
    URL.applicationSupportDirectory
      .appending(path: "Browser", directoryHint: .isDirectory)
      .appending(path: "\(name).hsts.sqlite")
  }

  /// Opens the store. A file that cannot be opened is left as it is, and the
  /// app keeps HSTS hosts in memory rather than not starting.
  func makeStore() -> any HSTSStore {
    do {
      return try SQLiteHSTSStore(url: url)
    } catch {
      let path = url.path(percentEncoded: false)
      Self.logger.error(
        "Cannot open the HSTS store at \(path, privacy: .public): \(error, privacy: .public)")
      return InMemoryHSTSStore()
    }
  }
}
