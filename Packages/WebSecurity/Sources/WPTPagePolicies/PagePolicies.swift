import DOM
import Foundation
import MIMESniffing
import ScriptEngineInterface
import WebSecurity
import WebURL

/// A document's Content Security Policies, as a page run through `WPTTestharness` has them:
/// those the headers served with it give its response (its `.headers` or `.sub.headers` file,
/// and its directory's), or those it inherited, and those its
/// `<meta http-equiv="Content-Security-Policy">` elements deliver, looked for each time a
/// check asks. A policy found stays once its element leaves the `head`; one inserted and
/// removed between two checks is missed.
@MainActor
final class PagePolicies {
  /// The policies the document was made with.
  private let initialPolicies: [ContentSecurityPolicy]

  /// The origin `'self'` stands for when it is not the document's URL's: the one it stands for
  /// in the policies the document inherited.
  private let inheritedSelfOrigin: WebURL.Origin?

  /// The response's `X-Frame-Options` values, got, decoded, and split; nil for none.
  private let frameOptions: [String]?

  /// The `<meta>` elements found delivering a policy. An about:blank document made in this one
  /// has a tree of its own, whose elements may have the same IDs, so an element counts only
  /// with its content.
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
    initialPolicies =
      CSPList(
        contentSecurityPolicy: values("content-security-policy"),
        contentSecurityPolicyReportOnly: values("content-security-policy-report-only"),
        responseURL: WebURL("http://web-platform.test:8000/")!
      ).policies
    inheritedSelfOrigin = nil
    let options = values("x-frame-options")
    frameOptions =
      options.isEmpty ? nil : MIMEType.splitHeaderValue(options.joined(separator: ", "))
  }

  /// A clone of `list`, the policies of the document this one is made in.
  init(inheriting list: CSPList) {
    initialPolicies = list.policies
    inheritedSelfOrigin = list.selfOrigin
    frameOptions = nil
  }

  /// Whether the response at `url` that delivered the policies may be framed in documents with
  /// `ancestorOrigins`, its parent's first, by its `frame-ancestors` directives and its
  /// `X-Frame-Options`; `origin` is the one its document would have. Policies a document
  /// inherited came with no response of its own to check. A violation is not reported (#671).
  ///
  /// https://w3c.github.io/webappsec-csp/#frame-ancestors-navigation-response
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#the-x-frame-options-header
  func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool {
    guard inheritedSelfOrigin == nil, let url = WebURL(url) else { return true }
    let list = CSPList(policies: initialPolicies, selfOrigin: url.origin)
    let ancestors = ancestorOrigins.map(Self.webOrigin)
    return !list.shouldBlockNavigationResponse(at: url, ancestorOrigins: ancestors).isBlocked
      && XFrameOptions.allowsFraming(
        values: frameOptions, cspList: list, destinationOrigin: Self.webOrigin(origin),
        containerOrigins: ancestors)
  }

  private static func webOrigin(_ origin: DocumentOrigin) -> WebURL.Origin {
    switch origin {
    case .opaque: .opaque
    case .tuple(let serialized): WebURL(serialized)?.origin ?? .opaque
    }
  }

  /// Whether a header delivered a policy, enforced or report-only.
  var hasHeaderPolicies: Bool { initialPolicies.contains { $0.source == .header } }

  /// Whether an enforced `sandbox` directive without `allow-same-origin` gives the document an
  /// opaque origin.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#csp-derived-sandboxing-flags
  var sandboxesOrigin: Bool {
    initialPolicies.contains { policy in
      guard policy.disposition == .enforce, let sandbox = policy.directive(named: "sandbox")
      else { return false }
      return !sandbox.value.contains { $0.lowercased() == "allow-same-origin" }
    }
  }

  /// The document's CSP list: the policies it was made with, then those of the `<meta>`
  /// elements in its `head`, then those of the ones removed from it. For an element the parser
  /// inserted,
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
    return CSPList(
      policies: initialPolicies + metaPolicies, selfOrigin: inheritedSelfOrigin ?? origin)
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
