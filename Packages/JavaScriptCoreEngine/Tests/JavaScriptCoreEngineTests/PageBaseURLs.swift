import DOM
import ScriptEngineInterface
import WebURL

/// HTML's document base URL as a page answers it: the first `base` element with an `href`,
/// parsed against the document's URL, or the document's URL. Its fallback is simpler than the
/// page's (no about base URL), which these tests do not need.
@MainActor
final class PageBaseURLs: DocumentBaseURLs {
  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    let document = tree.nodeDocument(of: node)
    let url = tree.url(of: document)
    let href = tree.elements(withLocalName: "base", namespace: .htmlNamespace, in: document)
      .lazy.compactMap { tree.attribute(localName: "href", namespace: nil, of: $0) }.first
    guard let href, let fallback = WebURL(url), let base = WebURL(href, base: fallback) else {
      return url
    }
    return base.serialized
  }
}
