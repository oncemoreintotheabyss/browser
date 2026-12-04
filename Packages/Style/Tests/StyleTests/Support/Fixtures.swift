import Foundation
import Testing

/// Where the fixture files are, and how golden files are compared.
enum Fixtures {
  /// The package's `Tests/Fixtures` folder.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The package's folder.
  static let packageFolder = folder.deletingLastPathComponent().deletingLastPathComponent()

  /// The names, without extension, of the files with `fileExtension` in a
  /// folder of `Tests/Fixtures`, sorted.
  static func names(in folder: String, withExtension fileExtension: String) -> [String] {
    let files = try? FileManager.default.contentsOfDirectory(
      at: Self.folder.appending(path: folder),
      includingPropertiesForKeys: nil
    )
    return (files ?? [])
      .filter { $0.pathExtension == fileExtension }
      .map { $0.deletingPathExtension().lastPathComponent }
      .sorted()
  }

  /// The text of a fixture file.
  static func text(_ path: String) throws -> String {
    try String(contentsOf: folder.appending(path: path), encoding: .utf8)
  }

  /// Compares `actual` with the golden file at `path`. With
  /// `STYLE_RECORD_FIXTURES` set, writes it first: read the result before
  /// committing it, since it is only as right as the code that wrote it.
  static func expectGolden(
    _ actual: String,
    at path: String,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let file = folder.appending(path: path)
    if ProcessInfo.processInfo.environment["STYLE_RECORD_FIXTURES"] != nil {
      try actual.write(to: file, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: file, encoding: .utf8)
    #expect(actual == expected, sourceLocation: sourceLocation)
  }
}
