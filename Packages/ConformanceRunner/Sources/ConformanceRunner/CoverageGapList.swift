import Foundation

/// The gap lists of one coverage check: a folder with a file per spec module, `<module>.txt`,
/// one `CoverageGap` per line. A missing folder is no lists, and an empty list is no file.
struct CoverageGapList {
  var folder: URL

  /// Each module's entries, in the order its file lists them, by module name.
  func read() throws -> [(module: String, gaps: [CoverageGap])] {
    try modules().map { module in
      let text = try String(contentsOf: file(of: module), encoding: .utf8)
      let gaps = text.split(separator: "\n").map { CoverageGap(line: String($0)) }
      return (module, gaps)
    }
  }

  /// Writes each module's entries, sorted, and removes the files of modules with none.
  func write(_ lists: [String: [CoverageGap]]) throws {
    for module in try modules() where lists[module, default: []].isEmpty {
      try FileManager.default.removeItem(at: file(of: module))
    }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (module, gaps) in lists where !gaps.isEmpty {
      let lines = gaps.sorted { $0.feature < $1.feature }.map { $0.line + "\n" }
      try lines.joined().write(to: file(of: module), atomically: true, encoding: .utf8)
    }
  }

  private func file(of module: String) -> URL {
    folder.appending(path: module + ".txt")
  }

  private func modules() throws -> [String] {
    let path = folder.path(percentEncoded: false)
    guard FileManager.default.fileExists(atPath: path) else { return [] }
    return try FileManager.default.contentsOfDirectory(atPath: path)
      .filter { $0.hasSuffix(".txt") }
      .map { String($0.dropLast(4)) }
      .sorted()
  }
}
