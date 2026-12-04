import Foundation

/// A new, empty folder for one test's files. It is removed, with everything
/// in it, when the last reference to it goes away, so a test that holds one
/// cleans up after itself even when it fails.
final class TemporaryDirectory: Sendable {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appending(path: "BrowserDataTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  deinit {
    try? FileManager.default.removeItem(at: url)
  }

  /// The database file a store in this folder uses.
  var databaseURL: URL {
    url.appending(path: "BrowserData.sqlite")
  }
}
