import DOM
import DocumentLoader
import Fetch
import Infra

/// The referrer policy a document's `<meta name="referrer">` elements set: each one with a
/// non-empty `content` that is a referrer policy (after HTML's legacy values are mapped) sets
/// it in turn, so the last in tree order wins. Nil when none does.
///
/// Every one found once the document is parsed applies to all its subresources, since the
/// page fetches its subresources after parsing.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#meta-referrer
struct MetaReferrerPolicy {
  let document: LoadedDocument

  static let legacyValues = [
    "always": "unsafe-url",
    "default": "strict-origin-when-cross-origin",
    "never": "no-referrer",
    "origin-when-crossorigin": "origin-when-cross-origin",
  ]

  var policy: ReferrerPolicy? {
    let tree = document.tree.dom
    var policy: ReferrerPolicy?
    for node in tree.descendants(of: document.document) {
      guard tree.localName(of: node) == "meta", tree.namespaceURI(of: node) == .htmlNamespace,
        tree.attribute("name", of: node)?.lowercased() == "referrer",
        let content = tree.attribute("content", of: node)?.lowercased(), !content.isEmpty,
        let value = ReferrerPolicy(rawValue: Self.legacyValues[content] ?? content)
      else { continue }

      policy = value
    }
    return policy
  }
}
