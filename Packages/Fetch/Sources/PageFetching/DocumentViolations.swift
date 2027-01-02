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
  /// The violation of a request, whose blocked URI is a URL.
  init(_ violation: CSPViolation) {
    let blockedURI =
      if case .url(let url) = violation.resource { CSPViolationReport.stripped(url) } else { "" }
    self.init(
      effectiveDirective: violation.effectiveDirective, blockedURI: blockedURI,
      sample: violation.sample, originalPolicy: violation.policy.serialized,
      isReportOnly: violation.disposition == .report)
  }
}
