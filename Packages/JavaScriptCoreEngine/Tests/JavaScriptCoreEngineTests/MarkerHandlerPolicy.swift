import DOM
import ScriptEngineInterface

/// Blocks an event handler content attribute whose text mentions `blocked`, with one
/// `script-src-attr` violation, and keeps the names it was asked about.
@MainActor
final class MarkerHandlerPolicy: EventHandlerAttributeChecking {
  private(set) var asked: [String] = []

  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    asked.append(name)
    guard value.contains("blocked") else { return InlineBehaviorCheck(isBlocked: false) }
    let violation = SecurityPolicyViolation(
      effectiveDirective: "script-src-attr", blockedURI: "inline", sample: value,
      originalPolicy: "script-src-attr 'none'", isReportOnly: false)
    return InlineBehaviorCheck(isBlocked: true, violations: [violation])
  }
}
