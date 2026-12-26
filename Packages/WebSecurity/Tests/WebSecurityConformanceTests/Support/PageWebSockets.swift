import DOM
import Foundation
import ScriptEngineInterface
import WebSecurity
import WebURL

/// WebSocket connections as a page run through `WPTTestharness` makes them: nothing is
/// served, so each fails, after its fetch's Content Security Policy checks (`CSPList`) over
/// the page's policies (`PagePolicies`) report their violations, as the pages that force a
/// `connect-src` violation with `new WebSocket()` need.
///
/// https://fetch.spec.whatwg.org/#main-fetch
@MainActor
final class PageWebSockets: WebSocketConnecting {
  private let policies: PagePolicies

  /// The policies of the page's `.headers` file, beside the page, when it has one.
  init(headersFile: URL) {
    policies = PagePolicies(headersFile: headersFile)
  }

  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection {
    if let url = WebURL(request.url) {
      let list = policies.list(of: document, in: tree)
      let cspRequest = CSPRequest(url: url, destination: .none)
      let reported = list.reportViolations(for: cspRequest)
      let blocked = list.shouldBlock(cspRequest).violations
      client.report((reported + blocked).map(Self.violation))
    }
    client.failed()
    client.closed(code: 1006, reason: "", wasClean: false)
    return FailedConnection()
  }

  private static func violation(_ violation: CSPViolation) -> SecurityPolicyViolation {
    let blockedURI =
      if case .url(let url) = violation.resource { CSPViolationReport.stripped(url) } else { "" }
    return SecurityPolicyViolation(
      effectiveDirective: violation.effectiveDirective, blockedURI: blockedURI,
      sample: violation.sample, originalPolicy: violation.policy.serialized,
      isReportOnly: violation.disposition == .report)
  }
}

/// A connection that failed before it was established: there is nothing to send on or close.
@MainActor
final class FailedConnection: WebSocketConnection {
  func send(_ message: WebSocketMessage) {}

  func close(code: Int?, reason: String) {}
}
