import DOM
import Infra
import WebURL

extension DOMTree {
  /// The document base URL of `node`'s node document: the frozen base URL of
  /// its first `base` element with an `href`, or its fallback base URL when
  /// it has none. Computed each time, so a change to the `base` element or the
  /// document's URL shows at once.
  ///
  /// - Parameter isAllowed: "Is base allowed for Document?", the document's
  ///   Content Security Policy's answer about the `base` element's URL
  ///   (`base-uri`). A refused one leaves the fallback base URL. By default
  ///   the document has no policy.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
  public func baseURL(
    of node: NodeID, isAllowed: (WebURL) -> Bool = { _ in true }
  ) -> WebURL {
    let document = nodeDocument(of: node)
    let fallback = fallbackBaseURL(of: document)
    guard let base = firstBaseElementWithHref(in: document),
      let href = attribute(localName: "href", namespace: nil, of: base)
    else { return fallback }
    let frozen = frozenBaseURL(
      href: href, fallback: fallback, queryEncoding: queryEncoding(of: document))
    guard let frozen, isAllowed(frozen) else { return fallback }
    return frozen
  }

  /// The document's about base URL when the document's URL matches
  /// `about:srcdoc` or `about:blank` and it has one, and the document's URL
  /// otherwise. Whoever creates the document sets its about base URL; a
  /// `srcdoc` document without one, which the standard rules out, falls back
  /// to its URL.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#fallback-base-url
  func fallbackBaseURL(of document: NodeID) -> WebURL {
    let url = WebURL(url(of: document)) ?? .aboutBlank
    guard url.matchesAbout("blank") || url.matchesAbout("srcdoc"),
      let aboutBaseURL = aboutBaseURL(of: document).flatMap({ WebURL($0) })
    else { return url }
    return aboutBaseURL
  }

  /// A `base` element's `href` resolved against the fallback base URL, its
  /// query in the document's encoding, or nil when it does not parse or is a
  /// `data:` or `javascript:` URL, which leaves the fallback base URL.
  ///
  /// https://html.spec.whatwg.org/multipage/semantics.html#set-the-frozen-base-url
  private func frozenBaseURL(
    href: String,
    fallback: WebURL,
    queryEncoding: DocumentQueryEncoding?
  ) -> WebURL? {
    guard let url = WebURL(href, base: fallback, queryEncoding: queryEncoding),
      url.scheme != "data", url.scheme != "javascript"
    else { return nil }
    return url
  }

  /// The first `base` element in the HTML namespace, in tree order, that has
  /// an `href` attribute.
  func firstBaseElementWithHref(in document: NodeID) -> NodeID? {
    var next = following(document, within: document)
    while let node = next {
      if localName(of: node) == "base", namespaceURI(of: node) == .htmlNamespace,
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

  /// Whether the URL is `about:` followed by `path`, with no credentials or
  /// host; its query and fragment do not count.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#matches-about:blank
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#matches-about:srcdoc
  func matchesAbout(_ path: String) -> Bool {
    scheme == "about" && self.path == .opaque(path) && username.isEmpty && password.isEmpty
      && host == nil
  }
}
