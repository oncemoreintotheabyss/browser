import Foundation

/// Where the fixture files are, and how they are read.
enum Fixtures {
  /// The package's `Tests/Fixtures` folder.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The names, without extension, of the files with `fileExtension` in a
  /// folder of `Tests/Fixtures`, sorted.
  static func names(in folder: String, withExtension fileExtension: String = "json") -> [String] {
    let files = try? FileManager.default.contentsOfDirectory(
      at: Self.folder.appending(path: folder),
      includingPropertiesForKeys: nil
    )
    return (files ?? [])
      .filter { $0.pathExtension == fileExtension }
      .map { $0.deletingPathExtension().lastPathComponent }
      .sorted()
  }

  /// Decodes the JSON fixture `name` of a folder of `Tests/Fixtures`.
  static func decode<Value: Decodable>(
    _ type: Value.Type,
    from name: String,
    in folder: String
  ) throws -> Value {
    let file = Self.folder.appending(path: "\(folder)/\(name).json")
    return try JSONDecoder().decode(type, from: Data(contentsOf: file))
  }
}
