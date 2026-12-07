import Foundation
import Testing

/// Where the tests' files are, found relative to this source file.
enum Paths {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Suites/qifs`, failing with a hint when `script/bootstrap` has not run.
  static func suite() throws -> URL {
    let url = package.appending(path: "Suites/qifs").resolvingSymlinksInPath()
    try #require(
      FileManager.default.fileExists(atPath: url.path(percentEncoded: false)),
      "Suites/qifs is missing: run script/bootstrap"
    )
    return url
  }
}
