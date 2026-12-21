import DOM
import DocumentLoader
import Infra
import WebSecurity

/// The Content Security Policies a document's `<meta http-equiv="Content-Security-Policy">`
/// elements deliver, in tree order: only a child of a `head`, with a non-empty `content`, and
/// without `report-uri`, `frame-ancestors`, and `sandbox`.
///
/// Every one found once the document is parsed applies to all its subresources, though the
/// standard applies one only from when it is inserted, since the page fetches its
/// subresources after parsing.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#attr-meta-http-equiv-content-security-policy
struct MetaContentSecurityPolicies {
  let document: LoadedDocument

  var policies: [ContentSecurityPolicy] {
    let tree = document.tree.dom
    return tree.descendants(of: document.document).compactMap { node in
      guard isHTML("meta", node, in: tree),
        let httpEquiv = tree.attribute("http-equiv", of: node),
        httpEquiv.lowercased() == "content-security-policy",
        let parent = tree.parent(of: node), isHTML("head", parent, in: tree),
        let content = tree.attribute("content", of: node), !content.isEmpty
      else { return nil }
      return ContentSecurityPolicy(parsingMetaContent: content)
    }
  }

  private func isHTML(_ localName: String, _ node: NodeID, in tree: DOMTree) -> Bool {
    tree.localName(of: node) == localName && tree.namespaceURI(of: node) == .htmlNamespace
  }
}
