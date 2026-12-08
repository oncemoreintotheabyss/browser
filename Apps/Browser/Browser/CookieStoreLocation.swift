import Cookies
import Foundation
import os

/// Where the app keeps its cookies: one SQLite file beside the data store,
/// `Browser/<name>.cookies.sqlite` in the app's Application Support folder.
struct CookieStoreLocation {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.Browser",
    category: "CookieStore"
  )

  /// The data store's name, so a scratch data store has scratch cookies.
  let name: String

  var url: URL {
    URL.applicationSupportDirectory
      .appending(path: "Browser", directoryHint: .isDirectory)
      .appending(path: "\(name).cookies.sqlite")
  }

  /// Opens the store. A file that cannot be opened (one written by a newer
  /// version, say) is left as it is, and the app keeps cookies in memory
  /// rather than not starting.
  func makeStore() -> any CookieStore {
    do {
      return try SQLiteCookieStore(url: url)
    } catch {
      let path = url.path(percentEncoded: false)
      Self.logger.error(
        "Cannot open the cookie store at \(path, privacy: .public): \(error, privacy: .public)")
      return InMemoryCookieStore()
    }
  }
}
