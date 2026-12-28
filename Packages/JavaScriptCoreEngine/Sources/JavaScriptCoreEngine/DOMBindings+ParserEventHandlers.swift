import DOM

/// The event handler content attributes the parser set, which reach the bindings only when
/// the element's wrapper is made (`Bindings/EventHandlerAttributes.js`): with the page's
/// check of them, each HTML element the parser inserted with an `on` attribute gets its
/// wrapper before the next script runs, so that a blocked one fires its violation then.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes:concept-element-attributes-change-ext
extension DOMBindings {
  /// Makes the wrappers of the document's HTML elements with an `on` attribute that no
  /// script has reached, in tree order. Without the page's `EventHandlerAttributeChecking`,
  /// nothing can tell, so it does not look.
  func readParserEventHandlerAttributes() {
    guard host.eventHandlerAttributes != nil, let document = host.document else { return }
    let dom = host.tree.dom
    let unreached = dom.descendants(of: document).filter { element in
      existingHandle(for: element) == nil && dom.namespaceURI(of: element) == .htmlNamespace
        && dom.attributes(of: element).contains { $0.localName.hasPrefix("on") }
    }
    for element in unreached {
      shared.invokeMethod("wrap", withArguments: [handle(for: element)])
    }
  }
}
