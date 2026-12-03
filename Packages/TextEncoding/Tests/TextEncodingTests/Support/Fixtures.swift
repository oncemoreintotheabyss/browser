import Foundation

/// Locations of test data, found relative to this file.
enum Fixtures {
  /// The package's root folder.
  static let packageRoot: URL = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Tests/Fixtures`, the data committed with the package.
  static let root: URL = packageRoot.appending(path: "Tests/Fixtures")

  /// The `encoding` folder of web-platform-tests, fetched by `script/bootstrap`.
  static let wptEncoding: URL = packageRoot.appending(path: "Suites/wpt/encoding")

  static func bytes(at url: URL) throws -> [UInt8] {
    [UInt8](try Data(contentsOf: url))
  }
}
