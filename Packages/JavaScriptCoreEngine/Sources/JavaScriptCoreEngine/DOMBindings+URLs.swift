import DOM
import ScriptEngineInterface

/// Native functions that parse URLs and set their attributes with the page's
/// ``URLParsing``: against the document's URL for `Request` and `Response.redirect()`, and
/// for the `URL` class.
///
/// https://url.spec.whatwg.org/#concept-url-parser
extension DOMBindings {
  func installURLFunctions() {
    define("hasURLParsing") { [unowned self] _ in .boolean(self.host.urls != nil) }
    define("documentURL") { [unowned self] _ in
      .string(self.host.document.map { self.host.tree.dom.url(of: $0) } ?? "about:blank")
    }
    // `setDocumentURL(url)`: the URL and history update steps' change of the document's URL.
    define("setDocumentURL") { [unowned self] arguments in
      if let document = self.host.document {
        self.host.tree.dom.setURL(arguments.string(0), of: document)
      }
      return .nothing
    }
    define("documentReferrer") { [unowned self] _ in .string(self.host.referrer) }
    define("documentBaseURL") { [unowned self] _ in
      guard let document = self.host.document else { return .string("about:blank") }
      return .string(Self.baseURL(of: document, in: self.host))
    }
    // The URL as `[href, origin, "credentials" or ""]`, or nothing when parsing fails.
    define("parseURL") { [unowned self] arguments in
      let base = arguments.optionalString(1)
      guard let parsed = self.host.urls?.parse(arguments.string(0), base: base) else {
        return .strings([])
      }
      return .strings([
        parsed.href, parsed.origin, parsed.includesCredentials ? "credentials" : "",
      ])
    }
    // `parseURLRecord(input, base)`: the URL's attributes, or nothing when parsing fails.
    define("parseURLRecord") { [unowned self] arguments in
      let parsed = self.host.urls?.parse(arguments.string(0), base: arguments.optionalString(1))
      return .strings(parsed.map { Self.attributes(of: $0) } ?? [])
    }
    // `setURLAttribute(href, attribute, value)`: the attributes of the URL `href` serializes
    // with one attribute set, or nothing when `href` does not parse.
    define("setURLAttribute") { [unowned self] arguments in
      guard let attribute = URLAttribute(rawValue: arguments.string(1)) else {
        return .strings([])
      }
      let changed = self.host.urls?.setting(
        attribute, to: arguments.string(2), on: arguments.string(0))
      return .strings(changed.map { Self.attributes(of: $0) } ?? [])
    }
  }

  /// The URL that the relative URLs of `node`'s node document, in `host`'s tree, resolve
  /// against: the document base URL, as the page's ``DocumentBaseURLs`` answers it, or the
  /// fallback base URL for a host without them.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
  static func baseURL(of node: NodeID, in host: DocumentHost) -> String {
    let dom = host.tree.dom
    if let baseURLs = host.baseURLs { return baseURLs.baseURL(of: node, in: dom) }
    return fallbackBaseURL(of: dom.nodeDocument(of: node), in: dom)
  }

  /// The fallback base URL of `document`: its about base URL, which it took from its creator,
  /// when it is about:blank or about:srcdoc and has one, and its URL otherwise.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#fallback-base-url
  private static func fallbackBaseURL(of document: NodeID, in dom: DOMTree) -> String {
    let url = dom.url(of: document)
    guard url == "about:blank" || url == "about:srcdoc" else { return url }
    return dom.aboutBaseURL(of: document) ?? url
  }

  /// A URL's attributes as one flat array of strings, each name then its value.
  private static func attributes(of url: ParsedURL) -> [String] {
    let settable = URLAttribute.allCases.flatMap { [$0.rawValue, url[$0]] }
    return ["href", url.href, "origin", url.origin] + settable
  }
}
