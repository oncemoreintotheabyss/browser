import Foundation
import ScriptEngineInterface

extension TestharnessPage {
  /// The headers the server would send with the page, from the files beside it: its
  /// directory's `__dir__.headers`, then its own `.headers`, each read from its `.sub.headers`
  /// with the server's substitutions instead when there is one, as wptserve's `load_headers`
  /// does. A line is split at its first colon and each side trimmed; a blank line is skipped.
  public var servedHeaders: [HeaderEntry] { headers(of: path, askedForAt: url) }

  /// The headers the server would send with the file at `url`, those its `pipe` parameter sets
  /// included: none for another site's URL, or a handler the server runs.
  func servedHeaders(at url: String) -> [HeaderEntry] {
    guard let path = servedPath(at: url) else { return [] }
    let headers = headers(of: path, askedForAt: url)
    guard let pipeline = ServerRequest(url: url).parameters["pipe"] else { return headers }
    return ServerPipes(pipeline).applied(to: headers)
  }

  private func headers(of path: String, askedForAt url: String) -> [HeaderEntry] {
    let file = root.appending(path: path)
    let directory = file.deletingLastPathComponent().appending(path: "__dir__")
    return headers(beside: directory, askedForAt: url) + headers(beside: file, askedForAt: url)
  }

  private func headers(beside file: URL, askedForAt url: String) -> [HeaderEntry] {
    let substituted = URL(filePath: file.path(percentEncoded: false) + ".sub.headers")
    let plain = URL(filePath: file.path(percentEncoded: false) + ".headers")
    let text: String
    if let read = try? String(contentsOf: substituted, encoding: .utf8) {
      text = ServerSubstitutions.headers(read, at: url)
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
