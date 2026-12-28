import DOM
import ScriptEngineInterface

/// The page's Content Security Policy check of an event handler content attribute, which
/// `Bindings/EventHandlerAttributes.js` asks before it takes the attribute's text as the
/// handler, through the host's `EventHandlerAttributeChecking`.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes:concept-element-attributes-change-ext
extension DOMBindings {
  func installEventHandlerAttributeFunctions() {
    // `isEventHandlerAttributeBlocked(element, name, value)`: whether the policy blocks it,
    // after firing its violations in a task.
    define("isEventHandlerAttributeBlocked") { [unowned self] arguments in
      guard let checking = self.host.eventHandlerAttributes, let element = arguments.node(0)
      else { return .boolean(false) }
      let check = checking.eventHandlerAttribute(
        element, name: arguments.string(1), value: arguments.string(2), in: self.host.tree.dom)
      self.report(check.violations)
      return .boolean(check.isBlocked)
    }
  }
}
