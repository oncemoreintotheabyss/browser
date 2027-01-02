import DOM
import ScriptEngineInterface
import WPTTestharness

/// Policies answered by the checks a test gives, the same for every document of the run.
@MainActor
final class GivenPolicies: DocumentPolicies {
  var scriptPolicy: (any ScriptPolicyChecking)?
  var requestPolicy: (any RequestPolicyChecking)?
  var trustedTypes: (any TrustedTypesEnforcement)?
  var policyDelivery: (any ContentSecurityPolicyDelivery)?
  var eventHandlerAttributes: (any EventHandlerAttributeChecking)?
  var inlineStyles: (any InlineStyleChecking)?
  var webSockets: (any WebSocketConnecting)?

  let sandboxesOrigin = false

  init(
    scriptPolicy: (any ScriptPolicyChecking)? = nil,
    requestPolicy: (any RequestPolicyChecking)? = nil,
    trustedTypes: (any TrustedTypesEnforcement)? = nil,
    policyDelivery: (any ContentSecurityPolicyDelivery)? = nil,
    eventHandlerAttributes: (any EventHandlerAttributeChecking)? = nil,
    inlineStyles: (any InlineStyleChecking)? = nil,
    webSockets: (any WebSocketConnecting)? = nil
  ) {
    self.scriptPolicy = scriptPolicy
    self.requestPolicy = requestPolicy
    self.trustedTypes = trustedTypes
    self.policyDelivery = policyDelivery
    self.eventHandlerAttributes = eventHandlerAttributes
    self.inlineStyles = inlineStyles
    self.webSockets = webSockets
  }

  func setServices(of host: DocumentHost) {
    host.trustedTypes = trustedTypes
    host.policyDelivery = policyDelivery
    host.eventHandlerAttributes = eventHandlerAttributes
    host.inlineStyles = inlineStyles
    if let webSockets { host.webSockets = webSockets }
  }

  func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool { true }

  func delivered(by headers: [HeaderEntry]) -> any DocumentPolicies { self }

  func inherited(from document: NodeID, in tree: DOMTree) -> any DocumentPolicies { self }
}
