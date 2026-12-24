import Foundation

/// The local files a page's stylesheets and images may be read from: any file, or only the
/// files inside some folders. A file outside them is treated as missing, as a failed fetch is.
struct ReadableFiles: Sendable {
  /// The folders' paths, each ending in a slash, or nil for any file.
  private let folderPaths: [String]?

  init(folders: [URL]?) {
    folderPaths = folders?.map { folder in
      let path = folder.standardizedFileURL.path(percentEncoded: false)
      return path.hasSuffix("/") ? path : path + "/"
    }
  }

  /// Whether the file at `fileURL` may be read.
  func contains(_ fileURL: URL) -> Bool {
    guard let folderPaths else { return true }
    let path = fileURL.standardizedFileURL.path(percentEncoded: false)
    return folderPaths.contains { path.hasPrefix($0) }
  }

  /// The contents of the file at `fileURL`, or nil when it may not be read or cannot be.
  func data(at fileURL: URL) -> Data? {
    guard contains(fileURL) else { return nil }
    return try? Data(contentsOf: fileURL)
  }
}
