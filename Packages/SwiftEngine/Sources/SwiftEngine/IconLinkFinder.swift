import DOM
import DocumentLoader
import EngineInterface
import Foundation
import Infra
import WebURL

/// The icons a document names: its HTML `link` elements whose `rel` names
/// an icon and whose `href` parses against the document's base URL, in tree
/// order.
///
/// https://html.spec.whatwg.org/multipage/links.html#rel-icon
struct IconLinkFinder {
  let document: LoadedDocument

  var links: [IconLink] {
    let tree = document.tree.dom
    let resolver = LinkResolver(tree: tree, document: document.document, documentURL: document.url)
    return tree.descendants(of: document.document).compactMap { node in
      guard tree.localName(of: node) == "link", tree.namespaceURI(of: node) == .htmlNamespace,
        let rel = tree.attribute("rel", of: node), IconLink.isIconRel(rel),
        let href = tree.attribute("href", of: node),
        let url = WebURL(href, base: resolver.baseURL).flatMap({ URL(string: $0.serialized) })
      else { return nil }

      return IconLink(url: url, rel: rel, sizes: tree.attribute("sizes", of: node))
    }
  }
}
