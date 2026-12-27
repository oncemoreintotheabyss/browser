import Foundation
import ScriptEngineInterface

extension TestharnessPage {
  /// The headers the server would send with the page, from the files beside it: its
  /// directory's `__dir__.headers`, then its own `.headers`, each read from its `.sub.headers`
  /// with the server's substitutions instead when there is one, as wptserve's `load_headers`
  /// does. A line is split at its first colon and each side trimmed; a blank line is skipped.
  public var servedHeaders: [HeaderEntry] {
    let file = root.appending(path: path)
    let directory = file.deletingLastPathComponent().appending(path: "__dir__")
    return Self.headers(beside: directory) + Self.headers(beside: file)
  }

  private static func headers(beside file: URL) -> [HeaderEntry] {
    let substituted = URL(filePath: file.path(percentEncoded: false) + ".sub.headers")
    let plain = URL(filePath: file.path(percentEncoded: false) + ".headers")
    let text: String
    if let read = try? String(contentsOf: substituted, encoding: .utf8) {
      text = ServerSubstitutions.apply(to: read)
    } else if let read = try? String(contentsOf: plain, encoding: .utf8) {
      text = read
    } else {
      return []
    }
    return text.split(whereSeparator: \.isNewline).map { line in
      let parts = line.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
      let value = parts.count > 1 ? parts[1] : ""
      return HeaderEntry(
        name: parts[0].trimmingCharacters(in: .whitespaces),
        value: value.trimmingCharacters(in: .whitespaces))
    }
  }
}
