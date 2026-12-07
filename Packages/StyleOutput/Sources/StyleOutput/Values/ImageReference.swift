/// An image a style names by URL: `url(...)` as written, and the URL it is
/// relative to.
///
/// [CSS Values 4, section 4.5](https://drafts.csswg.org/css-values-4/#relative-urls):
/// a relative URL in a stylesheet resolves against the stylesheet's URL,
/// and in a `style` element or attribute against the document's base URL.
/// Style does not resolve it: whoever loads images does, with `baseURL`,
/// or the document's base URL when that is nil. The pair is also the key
/// a styled tree's loaded images are kept under
/// (``StyledTree/setImage(_:for:)``).
///
/// In JSON: `{ "url": "a.png" }`, with `"baseURL"` when the style came from
/// a stylesheet with a URL of its own.
public struct ImageReference: Sendable, Hashable, Codable {
  public var url: String
  public var baseURL: String?

  public init(url: String, baseURL: String? = nil) {
    self.url = url
    self.baseURL = baseURL
  }
}
