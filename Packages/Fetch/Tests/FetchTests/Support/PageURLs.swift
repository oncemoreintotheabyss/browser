import ScriptEngineInterface
import WebURL

/// `WebURL`'s parser, as a page's `Request` class asks for it through
/// `ScriptEngineInterface`'s seam. The engine (SwiftEngine) gives its pages the same.
struct PageURLs: URLParsing {
  func parse(_ input: String, base: String?) -> ParsedURL? {
    let baseURL = base.flatMap { WebURL($0) }
    guard let url = WebURL(input, base: baseURL) else { return nil }
    return ParsedURL(
      href: url.serialized, origin: url.attributes.origin,
      includesCredentials: url.includesCredentials)
  }
}
