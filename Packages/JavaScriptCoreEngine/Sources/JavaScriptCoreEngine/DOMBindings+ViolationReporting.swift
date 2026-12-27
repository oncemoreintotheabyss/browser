import Foundation
import ScriptEngineInterface

/// The Content Security Policy violations the page reports, as the binding scripts read them
/// to fire `securitypolicyviolation` events (`Bindings/SecurityPolicyViolationEvent.js`).
/// The bindings are their host's `violationReporting` once installed.
extension DOMBindings: SecurityPolicyViolationReporting {
  /// Fires a `securitypolicyviolation` event at the document for each of `violations`, in a
  /// task, or at once in a realm with no timers. Nothing reads the tree before the task, so
  /// the page may report while the parser holds it.
  func report(_ violations: [SecurityPolicyViolation]) {
    guard !violations.isEmpty, let fire = shared.forProperty("fireViolations") else { return }
    let arguments: [Any] = [Self.violationObjects(violations)]
    guard let timers = host.timers else {
      return callFromHost(fire, withArguments: arguments)
    }
    _ = timers.startTimer(timeout: 0, isRepeating: false) { [weak self] in
      self?.callFromHost(fire, withArguments: arguments)
    }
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
