import DOM
import Foundation
import ScriptEngineInterface

/// How a page run through `WPTTestharness` had its Content Security Policies delivered, for
/// the bindings' nonce hiding: by header when its `.headers` file gives one (`PagePolicies`).
@MainActor
final class PagePolicyDelivery: ContentSecurityPolicyDelivery {
  private let policies: PagePolicies

  /// The policies of the page's `.headers` file, beside the page, when it has one.
  init(headersFile: URL) {
    policies = PagePolicies(headersFile: headersFile)
  }

  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool {
    policies.hasHeaderPolicies
  }
}
