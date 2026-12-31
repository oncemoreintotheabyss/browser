import DOM
import Foundation
import ScriptEngineInterface
import WebSecurity
import WebURL

/// A page's Content Security Policies, as a page run through `WPTTestharness` has them: those
/// the headers served with it give its response (its `.headers` or `.sub.headers` file, and
/// its directory's), and those its `<meta http-equiv="Content-Security-Policy">` elements
/// deliver, read each time a check asks.
struct PagePolicies {
  private let headerPolicies: [ContentSecurityPolicy]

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
  /// its `head`.
  func list(of document: NodeID, in tree: DOMTree) -> CSPList {
    let metaPolicies = tree.elements(withTagName: "meta", in: document).compactMap { meta in
      let equiv = tree.attribute(localName: "http-equiv", namespace: nil, of: meta)
      guard equiv?.lowercased() == "content-security-policy",
        let parent = tree.parent(of: meta), tree.localName(of: parent) == "head",
        let content = tree.attribute(localName: "content", namespace: nil, of: meta)
      else { return nil as ContentSecurityPolicy? }
      return ContentSecurityPolicy(parsingMetaContent: content)
    }
    let origin = (WebURL(tree.url(of: document)) ?? WebURL("about:blank")!).origin
    return CSPList(policies: headerPolicies + metaPolicies, selfOrigin: origin)
  }
}
