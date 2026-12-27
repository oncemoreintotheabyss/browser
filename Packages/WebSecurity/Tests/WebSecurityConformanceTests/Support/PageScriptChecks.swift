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
/// An element's nonce is its `nonce` attribute: the bindings keep a hidden nonce where this
/// cannot read it.
@MainActor
final class PageScriptChecks: ScriptPolicyChecking {
  private let policies: PagePolicies

  /// The policies of the page's `.headers` file, beside the page, when it has one.
  init(headersFile: URL) {
    policies = PagePolicies(headersFile: headersFile)
  }

  func inlineScript(
    _ element: NodeID, text: String, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    let attributes = tree.attributes(of: element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    let inline = CSPInlineElement(
      isScript: true, attributes: attributes, nonce: Self.nonce(of: element, in: tree),
      isParserInserted: isParserInserted)
    let list = policies.list(of: tree.nodeDocument(of: element), in: tree)
    return Self.check(list.shouldBlockInline(inline, type: .script, source: text))
  }

  func scriptRequest(
    _ request: ResourceRequest, element: NodeID, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    guard let url = WebURL(request.url) else { return ScriptPolicyCheck(isBlocked: false) }
    let cspRequest = CSPRequest(
      url: url, destination: .script, nonce: Self.nonce(of: element, in: tree),
      integrityMetadata: request.integrity,
      parserMetadata: isParserInserted ? .parserInserted : .notParserInserted)
    let list = policies.list(of: tree.nodeDocument(of: element), in: tree)
    let reported = list.reportViolations(for: cspRequest)
    let blocked = list.shouldBlock(cspRequest)
    return ScriptPolicyCheck(
      isBlocked: blocked.isBlocked,
      violations: (reported + blocked.violations).map(Self.violation))
  }

  private static func nonce(of element: NodeID, in tree: DOMTree) -> String {
    tree.attribute(localName: "nonce", namespace: nil, of: element) ?? ""
  }

  private static func check(_ result: CSPCheckResult) -> ScriptPolicyCheck {
    ScriptPolicyCheck(isBlocked: result.isBlocked, violations: result.violations.map(violation))
  }

  private static func violation(_ violation: CSPViolation) -> SecurityPolicyViolation {
    let report = CSPViolationReport(violation)
    return SecurityPolicyViolation(
      effectiveDirective: report.effectiveDirective, blockedURI: report.blockedURL,
      sample: report.sample, originalPolicy: report.originalPolicy,
      isReportOnly: violation.disposition == .report)
  }
}
