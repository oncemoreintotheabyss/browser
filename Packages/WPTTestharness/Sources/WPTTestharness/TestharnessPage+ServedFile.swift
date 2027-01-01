import Foundation

extension TestharnessPage {
  /// The text the server would serve for `url`: the file at its path in the checkout, with
  /// the server's substitutions when its name asks for them; nil for a file that is not
  /// there, another site's URL, or a handler the server runs.
  func servedFile(at url: String) -> String? {
    guard let path = servedPath(at: url),
      let text = try? String(contentsOf: root.appending(path: path), encoding: .utf8)
    else { return nil }
    return ServerSubstitutions.served(text, at: url)
  }

  /// The path in the checkout of the file the server would serve for `url`; nil for another
  /// site's URL, or a handler the server runs.
  func servedPath(at url: String) -> String? {
    guard let parsed = URL(string: url), parsed.host()?.hasSuffix("web-platform.test") == true
    else { return nil }
    let path = parsed.path(percentEncoded: false)
    return path.hasSuffix(".py") ? nil : path
  }
}
