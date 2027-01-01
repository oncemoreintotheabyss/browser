import DOM
import ScriptEngineInterface

/// Keeps the event handler content attributes (`onclick="..."`) that a document's Content
/// Security Policy blocks from becoming handlers, whether the parser or a script set them.
@MainActor
final class EventHandlerPolicy: EventHandlerAttributeChecking {
  private let policy: DocumentInlinePolicy

  init(policy: DocumentInlinePolicy) {
    self.policy = policy
  }

  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    InlineBehaviorCheck(isBlocked: !policy.allowsEventHandler(element, text: value, in: tree))
  }
}
