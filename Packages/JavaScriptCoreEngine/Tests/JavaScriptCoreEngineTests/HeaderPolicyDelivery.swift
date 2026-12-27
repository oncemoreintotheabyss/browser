import DOM
import ScriptEngineInterface

/// A page whose documents' policies all came in a header, or none did: the page's answer,
/// faked, since these tests read no Content Security Policy.
@MainActor
final class HeaderPolicyDelivery: ContentSecurityPolicyDelivery {
  let isHeaderDelivered: Bool

  init(isHeaderDelivered: Bool = true) {
    self.isHeaderDelivered = isHeaderDelivered
  }

  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool {
    isHeaderDelivered
  }
}
