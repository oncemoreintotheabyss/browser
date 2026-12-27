/// Where the page reports the Content Security Policy violations it finds outside the
/// engine, such as when it prepares a document's `script` elements, so that the document's
/// realm fires them: an engine's bindings conform, and give themselves to the `DocumentHost`
/// they reach the page through as its `violationReporting`.
///
/// https://w3c.github.io/webappsec-csp/#report-violation
@MainActor
public protocol SecurityPolicyViolationReporting: AnyObject {
  /// Fires a `securitypolicyviolation` event at the host's document for each of
  /// `violations`, in order, in a task, as "report a violation" does for a violation whose
  /// global object is a window.
  func report(_ violations: [SecurityPolicyViolation])
}
