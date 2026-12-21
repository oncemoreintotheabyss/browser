import DOM
import Infra
import WebSecurity
import WebURL

/// Finds the link a node is part of and the address it goes to.
struct LinkResolver: Sendable {
  let tree: DOMTree
  let document: NodeID

  /// The document's own address, what a `base` element is resolved against.
  let documentURL: WebURL

  /// The address relative links are resolved against: the first `base`
  /// element with an `href`, resolved against the document's address, or
  /// the document's address when there is none, it does not parse, or the
  /// document's CSP list blocks it (`base-uri`).
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
  /// https://html.spec.whatwg.org/multipage/semantics.html#set-the-frozen-base-url
  let baseURL: WebURL

  init(tree: DOMTree, document: NodeID, documentURL: WebURL, cspList: CSPList? = nil) {
    self.tree = tree
    self.document = document
    self.documentURL = documentURL
    let base = tree.descendants(of: document).first { node in
      Self.isHTMLElement(node, named: "base", in: tree) && tree.attribute("href", of: node) != nil
    }
    let frozen = base.flatMap { tree.attribute("href", of: $0) }.flatMap {
      WebURL($0, base: documentURL)
    }
    let isBlocked = frozen.map { cspList?.shouldBlockBase($0).isBlocked == true } ?? false
    baseURL = isBlocked ? documentURL : frozen ?? documentURL
  }

  /// The address of the nearest `a` or `area` element with an `href` that
  /// is `node` or one of its ancestors, or nil when there is none or its
  /// `href` does not parse. Any scheme is returned; what to follow is the
  /// page's decision.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#following-hyperlinks-2
  func link(from node: NodeID) -> WebURL? {
    var current: NodeID? = node
    while let candidate = current {
      let isAnchor =
        Self.isHTMLElement(candidate, named: "a", in: tree)
        || Self.isHTMLElement(candidate, named: "area", in: tree)
      if isAnchor, let href = tree.attribute("href", of: candidate) {
        return WebURL(href, base: baseURL)
      }
      current = tree.parent(of: candidate)
    }
    return nil
  }

  /// The `download` attribute of the link `node` is part of (empty when
  /// it has no value), or nil when that link has none or there is no link.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#attr-hyperlink-download
  func downloadName(from node: NodeID) -> String? {
    var current: NodeID? = node
    while let candidate = current {
      let isAnchor =
        Self.isHTMLElement(candidate, named: "a", in: tree)
        || Self.isHTMLElement(candidate, named: "area", in: tree)
      if isAnchor, tree.attribute("href", of: candidate) != nil {
        return tree.attribute("download", of: candidate)
      }
      current = tree.parent(of: candidate)
    }
    return nil
  }

  private static func isHTMLElement(_ node: NodeID, named name: String, in tree: DOMTree) -> Bool {
    tree.localName(of: node) == name && tree.namespaceURI(of: node) == .htmlNamespace
  }
}
