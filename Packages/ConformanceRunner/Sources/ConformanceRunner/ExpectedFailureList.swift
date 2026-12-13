import Foundation

/// A list of the cases expected to fail or error: one case ID per line, sorted. A missing file
/// is an empty list, and an empty list is written as no file.
struct ExpectedFailureList {
  var file: URL

  func read() throws -> Set<String> {
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return []
    }
    let text = try String(contentsOf: file, encoding: .utf8)
    return Set(text.split(separator: "\n").map(String.init))
  }

  func write(_ ids: Set<String>) throws {
    guard !ids.isEmpty else {
      try? FileManager.default.removeItem(at: file)
      return
    }
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try ids.sorted().map { $0 + "\n" }.joined().write(to: file, atomically: true, encoding: .utf8)
  }
}
