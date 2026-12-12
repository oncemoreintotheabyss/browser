import DOM
import WebURL

extension DOMTree {
  /// The document base URL of `node`'s node document: the frozen base URL of
  /// its first `base` element with an `href`, or its fallback base URL when
  /// it has none. Computed each time, so a change to the `base` element or the
  /// document's URL shows at once.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
  public func baseURL(of node: NodeID) -> WebURL {
    let document = nodeDocument(of: node)
    let fallback = fallbackBaseURL(of: document)
    guard let base = firstBaseElementWithHref(in: document),
      let href = attribute(localName: "href", namespace: nil, of: base)
    else { return fallback }
    return frozenBaseURL(href: href, fallback: fallback, queryEncoding: queryEncoding(of: document))
  }

  /// The document's URL. The standard's other cases (an `iframe` `srcdoc`
  /// document, an `about:blank` document with a creator) need browsing
  /// contexts, which this package does not know about.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#fallback-base-url
  func fallbackBaseURL(of document: NodeID) -> WebURL {
    WebURL(url(of: document)) ?? .aboutBlank
  }

  /// A `base` element's `href` resolved against the fallback base URL, its
  /// query in the document's encoding, or the fallback base URL when it does
  /// not parse.
  ///
  /// https://html.spec.whatwg.org/multipage/semantics.html#set-the-frozen-base-url
  func frozenBaseURL(
    href: String,
    fallback: WebURL,
    queryEncoding: DocumentQueryEncoding?
  ) -> WebURL {
    WebURL(href, base: fallback, queryEncoding: queryEncoding) ?? fallback
  }

  /// The first `base` element in the HTML namespace, in tree order, that has
  /// an `href` attribute.
  func firstBaseElementWithHref(in document: NodeID) -> NodeID? {
    var next = following(document, within: document)
    while let node = next {
      if localName(of: node) == "base", namespaceURI(of: node) == Namespace.html,
        attribute(localName: "href", namespace: nil, of: node) != nil
      {
        return node
      }
      next = following(node, within: document)
    }
    return nil
  }
}

extension WebURL {
  /// `about:blank`, which always parses.
  static let aboutBlank = WebURL("about:blank")!
}
