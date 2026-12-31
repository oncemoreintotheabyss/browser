import DOM
import Foundation
import ScriptEngineInterface
import WebSecurity
import WebURL

/// A page's Content Security Policies, as a page run through `WPTTestharness` has them: those
/// the headers served with it give its response (its `.headers` or `.sub.headers` file, and
/// its directory's), and those its `<meta http-equiv="Content-Security-Policy">` elements
/// deliver, looked for each time a check asks. A policy found stays once its element leaves
/// the `head`; one inserted and removed between two checks is missed.
@MainActor
final class PagePolicies {
  private let headerPolicies: [ContentSecurityPolicy]

  /// The `<meta>` elements found delivering a policy. A page's frames have trees of their
  /// own, whose elements may have the same IDs, so an element counts only with its content.
  private var delivered: Set<DeliveringElement> = []

  private struct DeliveringElement: Hashable {
    var element: NodeID
    var content: String
  }

  /// The policies of the headers the server sends with the page
  /// (`TestharnessPage.servedHeaders`).
  init(servedHeaders: [HeaderEntry]) {
    let values = { (name: String) in
      servedHeaders.filter { $0.name.lowercased() == name }.map(\.value)
    }
    headerPolicies =
      CSPList(
        contentSecurityPolicy: values("content-security-policy"),
        contentSecurityPolicyReportOnly: values("content-security-policy-report-only"),
        responseURL: WebURL("http://web-platform.test:8000/")!
      ).policies
  }

  /// Whether the headers served with the page deliver a policy, enforced or report-only.
  var hasHeaderPolicies: Bool { !headerPolicies.isEmpty }

  /// The document's CSP list: the response's policies, then those of the `<meta>` elements in
  /// its `head`, then those of the ones removed from it. For an element the parser inserted,
  /// checked after the parser went on, it leaves out the `<meta>` elements that come later in
  /// the document, whose policies were not there yet.
  ///
  /// https://w3c.github.io/webappsec-csp/#meta-element
  func list(
    of document: NodeID, in tree: DOMTree, forParserInserted inserted: NodeID? = nil
  ) -> CSPList {
    let elements = tree.elements(withTagName: "meta", in: document).compactMap { meta in
      Self.isInHead(meta, in: tree) ? Self.deliveringElement(meta, in: tree) : nil
    }
    let removed = delivered.filter { found in
      tree.isValid(found.element) && !Self.isInHead(found.element, in: tree)
        && Self.deliveringElement(found.element, in: tree) == found
        && tree.nodeDocument(of: found.element) == document
    }
    delivered.formUnion(elements)
    let later = inserted.map { inserted in
      Set(tree.descendants(of: document).drop { $0 != inserted })
    }
    let metaPolicies = (elements + removed)
      .filter { later?.contains($0.element) != true }
      .compactMap { ContentSecurityPolicy(parsingMetaContent: $0.content) }
    let origin = (WebURL(tree.url(of: document)) ?? WebURL("about:blank")!).origin
    return CSPList(policies: headerPolicies + metaPolicies, selfOrigin: origin)
  }

  /// `node` and its `content`, when it is a `<meta>` element that names a policy.
  private static func deliveringElement(_ node: NodeID, in tree: DOMTree) -> DeliveringElement? {
    guard tree.kind(of: node) == .element, tree.localName(of: node) == "meta",
      let equiv = tree.attribute(localName: "http-equiv", namespace: nil, of: node),
      equiv.lowercased() == "content-security-policy",
      let content = tree.attribute(localName: "content", namespace: nil, of: node)
    else { return nil }
    return DeliveringElement(element: node, content: content)
  }

  private static func isInHead(_ element: NodeID, in tree: DOMTree) -> Bool {
    tree.isConnected(element) && tree.parent(of: element).flatMap(tree.localName) == "head"
  }
}
