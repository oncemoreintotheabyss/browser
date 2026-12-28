import DOM

/// The document's Content Security Policy check of an event handler content attribute
/// (`onclick="..."`), which an engine asks in the attribute's change steps before it takes the
/// attribute's text as the handler: "should element's inline behavior be blocked by Content
/// Security Policy?" with type "script attribute".
///
/// The page owns Content Security Policy; the engine owns event handlers and fires the
/// violations a check gives, in a task.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes:concept-element-attributes-change-ext
/// https://w3c.github.io/webappsec-csp/#should-block-inline
@MainActor
public protocol EventHandlerAttributeChecking: AnyObject {
  /// Whether the event handler content attribute `name` of `element`, set to `value`, is
  /// blocked, and the violations to report.
  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck
}

/// The outcome of "should element's inline behavior be blocked": whether it blocked, and the
/// violations to report. A report-only policy adds a violation without blocking.
public struct InlineBehaviorCheck: Equatable, Sendable {
  public var isBlocked: Bool
  public var violations: [SecurityPolicyViolation]

  public init(isBlocked: Bool, violations: [SecurityPolicyViolation] = []) {
    self.isBlocked = isBlocked
    self.violations = violations
  }
}
