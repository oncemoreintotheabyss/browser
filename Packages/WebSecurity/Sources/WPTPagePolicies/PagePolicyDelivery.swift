import DOM
import Foundation
import ScriptEngineInterface

/// How a page run through `WPTTestharness` had its Content Security Policies delivered, for
/// the bindings' nonce hiding: by header when the headers served with it give one (`PagePolicies`).
@MainActor
final class PagePolicyDelivery: ContentSecurityPolicyDelivery {
  private let policies: PagePolicies

  init(policies: PagePolicies) {
    self.policies = policies
  }

  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool {
    policies.hasHeaderPolicies
  }
}
