import Foundation
import ScriptEngineInterface

/// The Content Security Policy violations the page reports, as the binding scripts read them
/// to fire `securitypolicyviolation` events (`Bindings/SecurityPolicyViolationEvent.js`).
/// The bindings are their host's `violationReporting` once installed.
extension DOMBindings: SecurityPolicyViolationReporting {
  /// Fires a `securitypolicyviolation` event at the document for each of `violations`, in a
  /// task, or at once in a realm with no timers.
  func report(_ violations: [SecurityPolicyViolation]) {
    shared.invokeMethod("reportViolations", withArguments: [Self.violationObjects(violations)])
  }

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
