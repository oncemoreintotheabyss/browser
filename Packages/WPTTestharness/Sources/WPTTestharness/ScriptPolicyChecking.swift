import DOM
import ScriptEngineInterface

/// A page's Content Security Policy checks of its `script` elements, which the caller answers
/// over the document's CSP list (WebSecurity's `CSPList`): this package cannot depend on
/// WebSecurity, whose tests depend on this package.
///
/// The run asks before it runs an inline script, parser-inserted or inserted by a script, and
/// before it reads or fetches an external one, and reports each check's violations at the
/// document. Each check is given the element's cryptographic nonce, which nonce hiding may
/// have emptied its `nonce` attribute of.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
public protocol ScriptPolicyChecking: AnyObject {
  /// "Should element's inline behavior be blocked by Content Security Policy?" for the inline
  /// `script` element `element`, whose source text is `text` and whose cryptographic nonce
  /// is `nonce`, type "script", which the parser inserted when `isParserInserted` is true.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-inline
  func inlineScript(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck

  /// "Report Content Security Policy violations for request" and "should request be blocked
  /// by Content Security Policy?" for the request of the external `script` element
  /// `element`, whose cryptographic nonce is `nonce`, which the parser inserted when
  /// `isParserInserted` is true.
  ///
  /// https://w3c.github.io/webappsec-csp/#report-for-request
  /// https://w3c.github.io/webappsec-csp/#should-block-request
  func scriptRequest(
    _ request: ResourceRequest, element: NodeID, nonce: String, isParserInserted: Bool,
    in tree: DOMTree
  ) -> ScriptPolicyCheck
}

/// What a script check found: whether the script is blocked, and the violations to report,
/// a report-only policy's among them.
public struct ScriptPolicyCheck: Sendable, Hashable {
  public var isBlocked: Bool
  public var violations: [SecurityPolicyViolation]

  public init(isBlocked: Bool, violations: [SecurityPolicyViolation] = []) {
    self.isBlocked = isBlocked
    self.violations = violations
  }
}
