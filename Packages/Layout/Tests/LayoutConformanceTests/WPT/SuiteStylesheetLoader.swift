import Foundation
import Style

/// Reads the stylesheets a web-platform-tests page links to and imports
/// from the pinned checkout: a URL starting with `/` from the suite's root,
/// any other relative to the page or the importing stylesheet. What is not
/// in the checkout (fonts, `/resources/`) is left out, as a failed fetch is.
struct SuiteStylesheetLoader: StylesheetLoading {
  let file: URL
  let suiteRoot: URL

  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
    let base = baseURL.flatMap(URL.init(string:)) ?? file
    let resolved: URL?
    if url.hasPrefix("/") {
      resolved = suiteRoot.appending(path: String(url.dropFirst()))
    } else {
      resolved = URL(string: url, relativeTo: base)?.absoluteURL
    }
    guard let resolved, resolved.isFileURL,
      let text = try? String(contentsOf: resolved, encoding: .utf8)
    else { return nil }
    return FetchedStylesheet(url: resolved.absoluteString, text: text)
  }
}
