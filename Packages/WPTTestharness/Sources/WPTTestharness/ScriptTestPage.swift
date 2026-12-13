import Foundation

/// The page web-platform-tests' server wraps a script test in: a `.any.js` file as
/// `.any.html` and a `.window.js` file as `.window.html`, in a window. Its `// META:` lines
/// give the page's title and the scripts it loads before the test.
///
/// https://web-platform-tests.org/writing-tests/testharness.html#tests-for-other-or-multiple-globals-any-js
struct ScriptTestPage {
  /// The script's path in the checkout, such as `fetch/api/headers/headers-basic.any.js`.
  let path: String

  /// The script's text, for its metadata.
  let source: String

  static let suffixes = [".any.js", ".window.js"]

  static func isScriptTest(_ path: String) -> Bool {
    suffixes.contains { path.hasSuffix($0) }
  }

  /// The path the server serves the page at: the script's, ending `.html`.
  var pagePath: String { String(path.dropLast(".js".count)) + ".html" }

  /// The page, as the server's `any.html` and `window.html` templates write it.
  var html: String {
    let title = metadata("title").last.map { "<title>\(escaped($0))</title>\n" } ?? ""
    let scripts = metadata("script").map { "<script src=\"\(escaped($0))\"></script>\n" }
    return """
      <!doctype html>
      <meta charset=utf-8>
      \(title)<script>
      self.GLOBAL = {
        isWindow: function() { return true; },
        isWorker: function() { return false; },
        isShadowRealm: function() { return false; },
      };
      </script>
      <script src="/resources/testharness.js"></script>
      <script src="/resources/testharnessreport.js"></script>
      \(scripts.joined())<div id=log></div>
      <script src="/\(path)"></script>

      """
  }

  /// The values of the `// META: name=value` lines at the top of the script, in order.
  func metadata(_ name: String) -> [String] {
    var values: [String] = []
    for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix("//") else { break }
      let comment = trimmed.dropFirst(2).trimmingCharacters(in: .whitespaces)
      guard comment.hasPrefix("META:") else { continue }
      let entry = comment.dropFirst("META:".count).trimmingCharacters(in: .whitespaces)
      guard let equals = entry.firstIndex(of: "="), entry[..<equals] == name else { continue }
      values.append(String(entry[entry.index(after: equals)...]))
    }
    return values
  }

  private func escaped(_ text: String) -> String {
    text.replacing("&", with: "&amp;").replacing("<", with: "&lt;")
      .replacing("\"", with: "&quot;")
  }
}
