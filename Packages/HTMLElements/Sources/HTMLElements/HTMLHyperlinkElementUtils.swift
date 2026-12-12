import DOM
import WebURL

/// The URL attributes of an `a` or `area` element: `href`, its parts, and
/// their setters, as `HTMLHyperlinkElementUtils` has them.
///
/// The element's URL is not stored. Each read parses the `href` attribute
/// against the document base URL, which is what the standard's stored URL
/// would hold, since it is set again whenever `href` or the base URL changes.
/// A setter that changes the URL writes it, serialized, back to `href`.
///
/// https://html.spec.whatwg.org/multipage/links.html#htmlhyperlinkelementutils
public struct HTMLHyperlinkElementUtils: Sendable, Hashable {
  /// The `a` or `area` element.
  public var element: NodeID

  public init(_ element: NodeID) {
    self.element = element
  }

  /// The element's URL: its `href` parsed against the document base URL, or
  /// nil when it has no `href` or the `href` does not parse.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#concept-hyperlink-url-set
  public func url(in tree: DOMTree) -> WebURL? {
    guard let href = hrefAttribute(in: tree) else { return nil }
    return tree.encodingParseURL(href, relativeTo: element)
  }

  /// The URL, serialized; the `href` attribute as it is when it does not
  /// parse; the empty string when there is none.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-href
  public func href(in tree: DOMTree) -> String {
    guard let href = hrefAttribute(in: tree) else { return "" }
    return tree.encodingParseURL(href, relativeTo: element)?.serialized ?? href
  }

  /// Sets the `href` attribute.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-href
  public func setHref(_ value: String, in tree: inout DOMTree) {
    tree.setAttribute(Attribute(localName: "href", value: value), on: element)
  }

  /// The URL's origin, serialized, or the empty string without a URL.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-origin
  public func origin(in tree: DOMTree) -> String {
    url(in: tree)?.origin.serialized ?? ""
  }

  func hrefAttribute(in tree: DOMTree) -> String? {
    tree.attribute(localName: "href", namespace: nil, of: element)
  }

  /// Runs `change` on the URL's attributes and writes the URL back to `href`.
  /// Does nothing without a URL, or when the URL has the property `unless`
  /// names (the standard returns early then, leaving `href` alone).
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#update-href
  func change(
    in tree: inout DOMTree,
    unless skip: KeyPath<WebURL, Bool>? = nil,
    _ change: (inout WebURL.Attributes) -> Void
  ) {
    guard var url = url(in: tree) else { return }
    if let skip, url[keyPath: skip] { return }
    change(&url.attributes)
    setHref(url.serialized, in: &tree)
  }
}

extension WebURL {
  /// Whether the URL has no host, an empty host, or the `file` scheme.
  ///
  /// https://url.spec.whatwg.org/#cannot-have-a-username-password-port
  var cannotHaveUsernamePasswordPort: Bool {
    switch host {
    case nil, .some(.empty): true
    default: scheme == "file"
    }
  }
}
