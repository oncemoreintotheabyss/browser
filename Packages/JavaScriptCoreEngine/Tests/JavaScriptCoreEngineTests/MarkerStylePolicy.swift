import DOM
import ScriptEngineInterface

/// Blocks an inline style whose text mentions `blocked`, unless its element's nonce is `good`,
/// with one violation, and keeps what it was asked and told.
@MainActor
final class MarkerStylePolicy: InlineStyleChecking {
  /// The text of each style checked.
  private(set) var asked: [String] = []
  /// The `style` attribute of each element whose attribute it was told applies.
  private(set) var applied: [String] = []

  func styleElement(
    _ element: NodeID, text: String, nonce: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    check(text, isAllowed: nonce == "good", directive: "style-src-elem")
  }

  func styleAttribute(
    _ element: NodeID, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    check(value, isAllowed: false, directive: "style-src-attr")
  }

  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree) {
    applied.append(tree.attribute("style", of: element) ?? "")
  }

  private func check(_ text: String, isAllowed: Bool, directive: String) -> InlineBehaviorCheck {
    asked.append(text)
    guard text.contains("blocked"), !isAllowed else {
      return InlineBehaviorCheck(isBlocked: false)
    }
    let violation = SecurityPolicyViolation(
      effectiveDirective: directive, blockedURI: "inline", sample: text,
      originalPolicy: "style-src 'none'", isReportOnly: false)
    return InlineBehaviorCheck(isBlocked: true, violations: [violation])
  }
}
