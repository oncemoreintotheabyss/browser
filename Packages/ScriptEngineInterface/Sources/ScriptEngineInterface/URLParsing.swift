/// The URL Standard's parser, as a realm's classes need it: `Request` and
/// `Response.redirect()` resolve URLs against the page's.
///
/// The page supplies it, so that neither this seam nor a script engine depends on a URL
/// implementation.
///
/// https://url.spec.whatwg.org/#concept-url-parser
public protocol URLParsing {
  /// `input` parsed, resolved against `base` when given, or nil when the parser fails.
  func parse(_ input: String, base: String?) -> ParsedURL?
}

/// A parsed URL, as far as a realm's classes read it.
public struct ParsedURL: Equatable, Sendable {
  /// The URL, serialized.
  public var href: String

  /// Its origin, serialized: `null` for an opaque origin.
  public var origin: String

  /// Whether its username or password is not empty.
  public var includesCredentials: Bool

  public init(href: String, origin: String, includesCredentials: Bool) {
    self.href = href
    self.origin = origin
    self.includesCredentials = includesCredentials
  }
}
