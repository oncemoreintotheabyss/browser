import Foundation
import ScriptEngineInterface

/// The Content Security Policy violations the page reports, as the binding scripts read them
/// to fire `securitypolicyviolation` events (`Bindings/SecurityPolicyViolationEvent.js`).
extension DOMBindings {
  /// `violations` as the objects `bindings.reportViolations` and `bindings.fireViolations`
  /// take.
  static func violationObjects(_ violations: [SecurityPolicyViolation]) -> [NSDictionary] {
    violations.map { violation in
      [
        "effectiveDirective": violation.effectiveDirective,
        "blockedURI": violation.blockedURI,
        "sample": violation.sample,
        "originalPolicy": violation.originalPolicy,
        "disposition": violation.isReportOnly ? "report" : "enforce",
      ] as NSDictionary
    }
  }
}
