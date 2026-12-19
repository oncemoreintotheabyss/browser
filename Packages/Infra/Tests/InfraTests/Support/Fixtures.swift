import Foundation
import Testing

/// Locations of test data, found relative to this file.
enum Fixtures {
  /// `Tests/Fixtures`, the data committed with the package.
  static let root: URL = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The JSON array in the fixture file at `path`, inside `Tests/Fixtures`.
  static func cases(_ path: String) throws -> [[Any]] {
    let data = try Data(contentsOf: root.appending(path: path))
    return try #require(try JSONSerialization.jsonObject(with: data) as? [[Any]])
  }

  /// A JSON array of numbers as bytes.
  static func bytes(_ value: Any) throws -> [UInt8] {
    try #require(value as? [Int]).map { UInt8($0) }
  }
}
