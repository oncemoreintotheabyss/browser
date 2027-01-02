public import ScriptEngineInterface
public import WebSecurity

/// The Content Security Policies a document's requests are checked against, as they are when it
/// makes one, and where the violations `Fetcher` finds go: before the request goes out, at each
/// redirect, and on the response.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-csp-list
public struct DocumentRequestPolicies {
  let cspList: CSPList
  let report: @MainActor @Sendable (SecurityPolicyViolation) -> Void

  /// `report` reports a violation at the document, as its realm fires
  /// `securitypolicyviolation`.
  public init(
    cspList: CSPList, report: @escaping @MainActor @Sendable (SecurityPolicyViolation) -> Void
  ) {
    self.cspList = cspList
    self.report = report
  }
}
