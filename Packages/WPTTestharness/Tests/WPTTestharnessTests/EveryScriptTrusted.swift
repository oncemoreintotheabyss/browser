import DOM
import ScriptEngineInterface

/// Trusted Types as `require-trusted-types-for 'script'` alone would have them: every policy
/// may be created, and every sink needs a trusted type.
@MainActor
final class EveryScriptTrusted: TrustedTypesEnforcement {
  func policyCreation(
    named policyName: String, created: [String], document: NodeID, in tree: DOMTree
  ) -> TrustedTypesCheck {
    .allowed
  }

  func requiresTrustedTypes(document: NodeID, in tree: DOMTree, includingReportOnly: Bool)
    -> Bool
  {
    true
  }

  func sinkTypeMismatch(sink: String, source: String, document: NodeID, in tree: DOMTree)
    -> TrustedTypesCheck
  {
    TrustedTypesCheck(isBlocked: true)
  }
}
