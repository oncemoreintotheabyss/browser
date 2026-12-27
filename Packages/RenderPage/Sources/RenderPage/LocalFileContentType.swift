import Foundation

/// The `Content-Type` a local file is read with, from its extension, as a browser types a
/// `file:` URL: `.xht` and `.xhtml` are XHTML, which DocumentLoader parses as XML; anything
/// else has none, and is sniffed and read as HTML. web-platform-tests' server, wptserve, serves
/// both extensions as `application/xhtml+xml` too.
enum LocalFileContentType {
  static func of(_ url: URL) -> String? {
    switch url.pathExtension.lowercased() {
    case "xht", "xhtml": "application/xhtml+xml"
    default: nil
    }
  }
}
