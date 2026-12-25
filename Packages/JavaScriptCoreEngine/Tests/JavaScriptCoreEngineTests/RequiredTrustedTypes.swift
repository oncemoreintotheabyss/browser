import DOM
import ScriptEngineInterface

/// Enforcement as `require-trusted-types-for 'script'; trusted-types allowed default` would
/// answer, or the same report-only: the page's own reads the document's Content Security
/// Policies with WebSecurity.
@MainActor
final class RequiredTrustedTypes: TrustedTypesEnforcement {
  let isReportOnly: Bool
  private let policy = "require-trusted-types-for 'script'; trusted-types allowed default"

  init(isReportOnly: Bool = false) {
    self.isReportOnly = isReportOnly
  }

  func policyCreation(
    named policyName: String, created: [String], document: NodeID, in tree: DOMTree
  ) -> TrustedTypesCheck {
    guard !["allowed", "default"].contains(policyName) else { return .allowed }
    return check("trusted-types", "trusted-types-policy", sample: policyName)
  }

  func requiresTrustedTypes(document: NodeID, in tree: DOMTree, includingReportOnly: Bool)
    -> Bool
  {
    !isReportOnly || includingReportOnly
  }

  func sinkTypeMismatch(sink: String, source: String, document: NodeID, in tree: DOMTree)
    -> TrustedTypesCheck
  {
    check("require-trusted-types-for", "trusted-types-sink", sample: sink + "|" + source)
  }

  private func check(_ directive: String, _ blockedURI: String, sample: String)
    -> TrustedTypesCheck
  {
    let violation = TrustedTypesViolation(
      effectiveDirective: directive, blockedURI: blockedURI, sample: String(sample.prefix(60)),
      originalPolicy: policy, isReportOnly: isReportOnly)
    return TrustedTypesCheck(isBlocked: !isReportOnly, violations: [violation])
  }
}
