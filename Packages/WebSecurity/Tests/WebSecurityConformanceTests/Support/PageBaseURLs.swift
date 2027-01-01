import DOM
import HTMLElements
import ScriptEngineInterface
import WebSecurity

/// A document's base URL for a page run through `WPTTestharness`: HTMLElements' algorithm,
/// with this package's `base-uri` check over the page's policies (`PagePolicies`) deciding
/// whether its `base` element counts. A blocked one fires no violation.
@MainActor
final class PageBaseURLs: DocumentBaseURLs {
  private let policies: PagePolicies

  /// The policies of the headers the server sends with the page.
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    let list = policies.list(of: tree.nodeDocument(of: node), in: tree)
    return tree.baseURL(of: node) { !list.shouldBlockBase($0).isBlocked }.serialized
  }
}
