import Foundation
import Testing

/// Where the tests' input files are, found relative to this source file.
enum Fixtures {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// The bytes of a file in `Tests/Fixtures`.
  static func bytes(_ name: String) throws -> [UInt8] {
    Array(try Data(contentsOf: package.appending(path: "Tests/Fixtures/\(name)")))
  }

  /// The `.zst` files in a folder of `Suites/zstd/tests`, sorted, failing with a hint when the
  /// suite is missing.
  static func goldenFiles(in folder: String) throws -> [URL] {
    let directory = package.appending(path: "Suites/zstd/tests/\(folder)")
    try #require(
      FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)),
      "Suites/zstd is missing: run script/bootstrap"
    )
    return try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "zst" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
  }
}
