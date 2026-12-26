import DOM
import Foundation
import ScriptEngineInterface
import WebSecurity

/// This package's Trusted Types checks (`CSPList`) as a page run through `WPTTestharness`
/// asks for them, over the page's Content Security Policies (`PagePolicies`).
@MainActor
final class PageTrustedTypes: TrustedTypesEnforcement {
  private let policies: PagePolicies

  /// The policies of the page's `.headers` file, beside the page, when it has one.
  init(headersFile: URL) {
    policies = PagePolicies(headersFile: headersFile)
  }

  func policyCreation(
    named policyName: String, created: [String], document: NodeID, in tree: DOMTree
  ) -> TrustedTypesCheck {
    Self.check(
      policies.list(of: document, in: tree)
        .shouldBlockTrustedTypePolicyCreation(named: policyName, created: created))
  }

  func requiresTrustedTypes(document: NodeID, in tree: DOMTree, includingReportOnly: Bool)
    -> Bool
  {
    policies.list(of: document, in: tree).requiresTrustedTypes(
      includingReportOnly: includingReportOnly)
  }

  func sinkTypeMismatch(sink: String, source: String, document: NodeID, in tree: DOMTree)
    -> TrustedTypesCheck
  {
    Self.check(
      policies.list(of: document, in: tree).shouldBlockSinkTypeMismatch(sink: sink, source: source))
  }

  private static func check(_ result: CSPCheckResult) -> TrustedTypesCheck {
    TrustedTypesCheck(
      isBlocked: result.isBlocked,
      violations: result.violations.map { violation in
        TrustedTypesViolation(
          effectiveDirective: violation.effectiveDirective,
          blockedURI: violation.resource == .trustedTypesPolicy
            ? "trusted-types-policy" : "trusted-types-sink",
          sample: violation.sample, originalPolicy: violation.policy.serialized,
          isReportOnly: violation.disposition == .report)
      })
  }
}
