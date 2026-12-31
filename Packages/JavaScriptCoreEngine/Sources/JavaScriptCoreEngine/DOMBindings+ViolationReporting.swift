import DOM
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
    report(violations, at: nil)
  }

  /// Fires them at `element`, the violations' element, when it is still connected to the
  /// document in the task.
  ///
  /// https://w3c.github.io/webappsec-csp/#report-violation
  func report(_ violations: [SecurityPolicyViolation], at element: NodeID?) {
    guard !violations.isEmpty, let fire = shared.forProperty("fireViolations") else { return }
    var arguments: [Any] = [Self.violationObjects(violations)]
    if let element { arguments.append(handle(for: element)) }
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
