import CSSParser
import Foundation
import Style
import TextEncoding
import WebURL

/// Reads the stylesheets a local HTML file links to and imports from the
/// file system: each URL resolved against the file's own URL (or the
/// importing stylesheet's), only `file` URLs, decoded as CSS Syntax says
/// with the page's encoding as the fallback. Anything that cannot be read
/// is left out, as a failed fetch is, and so is a file `readableFiles` does not hold.
struct FileStylesheetLoader: StylesheetLoading {
  let documentURL: WebURL
  let documentEncoding: Encoding
  var readableFiles = ReadableFiles(folders: nil)

  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
    let base = baseURL.flatMap { WebURL($0) } ?? documentURL
    guard let resolved = WebURL(url, base: base), resolved.scheme == "file",
      let fileURL = URL(string: resolved.serialized),
      let data = readableFiles.data(at: fileURL)
    else { return nil }
    let text = CSSStylesheetDecoding.decode(Array(data), environmentEncoding: documentEncoding)
    return FetchedStylesheet(url: resolved.serialized, text: text)
  }
}
