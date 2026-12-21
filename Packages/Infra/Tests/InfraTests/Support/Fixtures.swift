import Foundation
import Testing

/// Locations of test data, found relative to this file.
enum Fixtures {
  /// `Tests/Fixtures/infra`, the data committed with the package: the home-grown tests'
  /// suite folder.
  static let root: URL = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/infra")

  /// The JSON array in the fixture file at `path`, inside `Tests/Fixtures/infra`.
  static func cases(_ path: String) throws -> [[Any]] {
    let data = try Data(contentsOf: root.appending(path: path))
    return try #require(try JSONSerialization.jsonObject(with: data) as? [[Any]])
  }

  /// The cases of one operation in a fixture file at `path` that maps each operation's name
  /// to its cases.
  static func cases(_ path: String, operation: String) throws -> [[Any]] {
    let data = try Data(contentsOf: root.appending(path: path))
    let operations = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return try #require(operations[operation] as? [[Any]])
  }

  /// The names of the operations in a fixture file at `path` that maps each operation's name
  /// to its cases, sorted.
  static func operations(_ path: String) throws -> [String] {
    let data = try Data(contentsOf: root.appending(path: path))
    let operations = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return operations.keys.sorted()
  }

  /// A JSON array of numbers as bytes.
  static func bytes(_ value: Any) throws -> [UInt8] {
    try #require(value as? [Int]).map { UInt8($0) }
  }

  /// A JSON array of numbers as UTF-16 code units, which, unlike a JSON string, can hold a
  /// lone surrogate that Foundation's parser accepts.
  static func codeUnits(_ value: Any) throws -> [UInt16] {
    try #require(value as? [Int]).map { UInt16($0) }
  }
}
