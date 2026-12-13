/// Native functions that parse URLs with the page's ``URLParsing``, against the document's
/// URL, for `Request` and `Response.redirect()`.
///
/// https://url.spec.whatwg.org/#concept-url-parser
extension DOMBindings {
  func installURLFunctions() {
    define("hasURLParsing") { _ in .boolean(self.host.urls != nil) }
    define("documentURL") { _ in
      .string(self.host.document.map { self.host.tree.dom.url(of: $0) } ?? "about:blank")
    }
    // The URL as `[href, origin, "credentials" or ""]`, or nothing when parsing fails.
    define("parseURL") { arguments in
      let base = arguments.optionalString(1)
      guard let parsed = self.host.urls?.parse(arguments.string(0), base: base) else {
        return .strings([])
      }
      return .strings([
        parsed.href, parsed.origin, parsed.includesCredentials ? "credentials" : "",
      ])
    }
  }
}
