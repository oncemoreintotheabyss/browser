import Foundation
import WebURL

/// What the input argument names: a URL as written when it parses as one and is an `http`,
/// `https`, or `file` URL or contains `://` (so `ftp://…` is refused by the loader rather than
/// read as a file), and anything else as a file path, relative to the working directory unless
/// it is absolute.
enum InputURL {
  static let schemes: Set = ["file", "http", "https"]

  static func url(for argument: String, in directory: URL) -> WebURL? {
    if let url = WebURL(argument), schemes.contains(url.scheme) || argument.contains("://") {
      return url
    }
    let fileURL = URL(filePath: argument, relativeTo: directory).standardizedFileURL
    return WebURL(fileURL.absoluteString)
  }
}
