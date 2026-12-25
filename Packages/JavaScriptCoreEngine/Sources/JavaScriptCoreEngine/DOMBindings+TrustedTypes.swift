import DOM
import Foundation
import ScriptEngineInterface

/// Native functions for Trusted Types' Content Security Policy checks, which the page answers
/// through its ``TrustedTypesEnforcement``. Without one, nothing requires trusted types and
/// every policy may be created.
///
/// A check crosses to the script as `{ blocked, violations }`, each violation with the
/// members a `securitypolicyviolation` event carries.
///
/// https://w3c.github.io/trusted-types/dist/spec/#integration-with-content-security-policy
extension DOMBindings {
  func installTrustedTypesFunctions() {
    // `trustedTypesPolicyCreation(policyName, createdPolicyNames)`.
    define("trustedTypesPolicyCreation") { [unowned self] arguments in
      guard let enforcement = self.host.trustedTypes, let document = self.host.document else {
        return Self.object(of: .allowed)
      }
      let check = enforcement.policyCreation(
        named: arguments.string(0), created: arguments.strings(1), document: document,
        in: self.host.tree.dom)
      return Self.object(of: check)
    }
    // `trustedTypesRequired(includingReportOnly)`.
    define("trustedTypesRequired") { [unowned self] arguments in
      guard let enforcement = self.host.trustedTypes, let document = self.host.document else {
        return .boolean(false)
      }
      return .boolean(
        enforcement.requiresTrustedTypes(
          document: document, in: self.host.tree.dom, includingReportOnly: arguments.boolean(0)))
    }
    // `trustedTypesSinkTypeMismatch(sink, source)`.
    define("trustedTypesSinkTypeMismatch") { [unowned self] arguments in
      guard let enforcement = self.host.trustedTypes, let document = self.host.document else {
        return Self.object(of: .allowed)
      }
      let check = enforcement.sinkTypeMismatch(
        sink: arguments.string(0), source: arguments.string(1), document: document,
        in: self.host.tree.dom)
      return Self.object(of: check)
    }
  }

  /// A check as the script reads it.
  private static func object(of check: TrustedTypesCheck) -> NativeResult {
    let violations = check.violations.map { violation in
      [
        "effectiveDirective": violation.effectiveDirective,
        "blockedURI": violation.blockedURI,
        "sample": violation.sample,
        "originalPolicy": violation.originalPolicy,
        "disposition": violation.isReportOnly ? "report" : "enforce",
      ] as NSDictionary
    }
    return .object(["blocked": check.isBlocked, "violations": violations] as NSDictionary)
  }
}
