import Foundation
import Testing

/// Where the tests' input files are, found relative to this source file.
enum Fixtures {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Tests/Fixtures`.
  static let root = package.appending(path: "Tests/Fixtures")

  /// `Suites/`, fetched by `script/bootstrap`.
  static let suites = package.appending(path: "Suites")

  /// The bytes of a file in `Suites/wpt`, failing with a hint when the suite is missing.
  static func wptData(_ path: String) throws -> Data {
    let url = suites.appending(path: "wpt/\(path)")
    try #require(
      FileManager.default.fileExists(atPath: url.path(percentEncoded: false)),
      "Suites/wpt is missing: run script/bootstrap"
    )
    return try Data(contentsOf: url)
  }
}
