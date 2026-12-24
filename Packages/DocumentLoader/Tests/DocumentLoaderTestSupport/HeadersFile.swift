import Foundation

/// The headers web-platform-tests serves a file with: `<file>.headers` beside it, one
/// `Name: value` per line.
public enum HeadersFile {
  /// Header values by lowercased name, in order; empty when there is no headers file.
  public static func headers(for file: URL) -> [String: [String]] {
    let url = file.deletingLastPathComponent().appending(path: file.lastPathComponent + ".headers")
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
    var headers: [String: [String]] = [:]
    for line in text.split(separator: "\n") {
      guard let colon = line.firstIndex(of: ":") else { continue }
      let name = line[..<colon].lowercased()
      let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
      headers[name, default: []].append(value)
    }
    return headers
  }

  /// The `Content-Type` values joined by `, `, as a header list's "get" does.
  public static func contentType(for file: URL) -> String? {
    headers(for: file)["content-type"]?.joined(separator: ", ")
  }
}
