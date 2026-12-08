import Foundation
import Testing

/// Where the tests' files are, found relative to this source file.
enum Paths {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Tests/Fixtures/<name>`.
  static func fixture(_ name: String) -> URL {
    package.appending(path: "Tests/Fixtures/\(name)")
  }

  /// `Suites/hpack-test-case`, failing with a hint when `script/bootstrap` has not run.
  static func suite() throws -> URL {
    let url = package.appending(path: "Suites/hpack-test-case").resolvingSymlinksInPath()
    try #require(
      FileManager.default.fileExists(atPath: url.path(percentEncoded: false)),
      "Suites/hpack-test-case is missing: run script/bootstrap"
    )
    return url
  }
}
