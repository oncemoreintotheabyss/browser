import Fetch
import ScriptEngineInterface
import WebSecurity

/// The Content Security Policy violations of a WebSocket connection's fetch, as its
/// `WebSocket` reports them at the document.
struct WebSocketViolations: CSPViolationReporter {
  let report: @MainActor @Sendable (SecurityPolicyViolation) -> Void

  func report(_ violation: CSPViolation) async {
    let blockedURI =
      if case .url(let url) = violation.resource { CSPViolationReport.stripped(url) } else { "" }
    await report(
      SecurityPolicyViolation(
        effectiveDirective: violation.effectiveDirective, blockedURI: blockedURI,
        sample: violation.sample, originalPolicy: violation.policy.serialized,
        isReportOnly: violation.disposition == .report))
  }
}
