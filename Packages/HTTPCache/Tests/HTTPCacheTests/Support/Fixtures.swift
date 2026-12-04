import Foundation

/// Where the tests' input files are, found relative to this source file.
enum Fixtures {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// `Tests/Fixtures`.
  static let root = package.appending(path: "Tests/Fixtures")
}
