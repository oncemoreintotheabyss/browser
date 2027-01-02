import Fetch
import ScriptEngineInterface
import WebSecurity

/// The Content Security Policy violations of a document's fetches, a WebSocket connection's
/// among them, as its realm reports them at the document.
struct DocumentViolations: CSPViolationReporter {
  let report: @MainActor @Sendable (SecurityPolicyViolation) -> Void

  func report(_ violation: CSPViolation) async {
    await report(SecurityPolicyViolation(violation))
  }
}

extension SecurityPolicyViolation {
  /// The violation as the event for it gives it, its blocked URI as a report has it.
  init(_ violation: CSPViolation) {
    self.init(
      effectiveDirective: violation.effectiveDirective,
      blockedURI: CSPViolationReport(violation).blockedURL,
      sample: violation.sample, originalPolicy: violation.policy.serialized,
      isReportOnly: violation.disposition == .report)
  }
}
