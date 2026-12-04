import Foundation

/// Where the tests' input files are, found relative to this source file.
enum Fixtures {
  /// The package's folder.
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Tests/Fixtures`: images made by `script/make-fixtures`, and a few by hand.
  static let root = package.appending(path: "Tests/Fixtures")

  /// web-platform-tests, fetched by `script/bootstrap`.
  static let wpt = package.appending(path: "Suites/wpt")

  /// The bytes of a file in `Tests/Fixtures`.
  static func data(_ name: String) throws -> Data {
    try Data(contentsOf: root.appending(path: name))
  }

  /// The bytes of a file in web-platform-tests.
  static func wptData(_ path: String) throws -> Data {
    try Data(contentsOf: wpt.appending(path: path))
  }
}
