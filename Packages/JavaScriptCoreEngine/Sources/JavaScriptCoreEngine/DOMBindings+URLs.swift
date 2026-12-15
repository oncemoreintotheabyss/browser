import ScriptEngineInterface

/// Native functions that parse URLs and set their attributes with the page's
/// ``URLParsing``: against the document's URL for `Request` and `Response.redirect()`, and
/// for the `URL` class.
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
    // `parseURLRecord(input, base)`: the URL's attributes, or nothing when parsing fails.
    define("parseURLRecord") { arguments in
      let parsed = self.host.urls?.parse(arguments.string(0), base: arguments.optionalString(1))
      return .strings(parsed.map { Self.attributes(of: $0) } ?? [])
    }
    // `setURLAttribute(href, attribute, value)`: the attributes of the URL `href` serializes
    // with one attribute set, or nothing when `href` does not parse.
    define("setURLAttribute") { arguments in
      guard let attribute = URLAttribute(rawValue: arguments.string(1)) else {
        return .strings([])
      }
      let changed = self.host.urls?.setting(
        attribute, to: arguments.string(2), on: arguments.string(0))
      return .strings(changed.map { Self.attributes(of: $0) } ?? [])
    }
  }

  /// A URL's attributes as one flat array of strings, each name then its value.
  private static func attributes(of url: ParsedURL) -> [String] {
    let settable = URLAttribute.allCases.flatMap { [$0.rawValue, url[$0]] }
    return ["href", url.href, "origin", url.origin] + settable
  }
}
