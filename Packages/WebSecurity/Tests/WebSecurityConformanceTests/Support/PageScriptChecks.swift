import DOM
import Foundation
import ScriptEngineInterface
import WPTTestharness
import WebSecurity
import WebURL

/// This package's Content Security Policy checks of a page's `script` elements (`CSPList`),
/// as a page run through `WPTTestharness` asks for them, over the page's policies
/// (`PagePolicies`): "should element's inline behavior be blocked" for an inline script, and
/// "report violations for request" and "should request be blocked" for an external one.
///
/// An element's nonce is the cryptographic nonce the run hands each check, which nonce hiding
/// may have emptied its `nonce` attribute of.
@MainActor
final class PageScriptChecks: ScriptPolicyChecking {
  private let policies: PagePolicies

  /// The policies of the headers the server sends with the page.
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func inlineScript(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    let attributes = tree.attributes(of: element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    let inline = CSPInlineElement(
      isScript: true, attributes: attributes, nonce: nonce, isParserInserted: isParserInserted)
    let list = policies.list(of: tree.nodeDocument(of: element), in: tree)
    return Self.check(list.shouldBlockInline(inline, type: .script, source: text))
  }

  func scriptRequest(
    _ request: ResourceRequest, element: NodeID, nonce: String, isParserInserted: Bool,
    in tree: DOMTree
  ) -> ScriptPolicyCheck {
    guard let url = WebURL(request.url) else { return ScriptPolicyCheck(isBlocked: false) }
    let cspRequest = CSPRequest(
      url: url, destination: .script, nonce: nonce,
      integrityMetadata: request.integrity,
      parserMetadata: isParserInserted ? .parserInserted : .notParserInserted)
    return Self.check(cspRequest, by: policies.list(of: tree.nodeDocument(of: element), in: tree))
  }

  /// "Report violations for request", then "should request be blocked", by `list`.
  static func check(_ request: CSPRequest, by list: CSPList) -> ScriptPolicyCheck {
    let reported = list.reportViolations(for: request)
    let blocked = list.shouldBlock(request)
    return ScriptPolicyCheck(
      isBlocked: blocked.isBlocked,
      violations: (reported + blocked.violations).map(violation))
  }

  private static func check(_ result: CSPCheckResult) -> ScriptPolicyCheck {
    ScriptPolicyCheck(isBlocked: result.isBlocked, violations: result.violations.map(violation))
  }

  /// The violation as a page's `securitypolicyviolation` event reports it.
  static func violation(_ violation: CSPViolation) -> SecurityPolicyViolation {
    let report = CSPViolationReport(violation)
    return SecurityPolicyViolation(
      effectiveDirective: report.effectiveDirective, blockedURI: report.blockedURL,
      sample: report.sample, originalPolicy: report.originalPolicy,
      isReportOnly: violation.disposition == .report)
  }
}
