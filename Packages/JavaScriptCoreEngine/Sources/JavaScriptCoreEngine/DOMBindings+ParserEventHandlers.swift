import DOM

/// The event handler content attributes the parser set, which reach the bindings only when
/// the element's wrapper is made (`Bindings/EventHandlerAttributes.js`). Those that matter
/// before a script reaches their element get its wrapper before the next script or loading
/// event: the body's and frameset's, which set the window's handlers, and with the page's
/// check of them every one, so that a blocked one fires its violation then.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-attributes:concept-element-attributes-change-ext
extension DOMBindings {
  /// Makes the wrappers of the document's HTML elements with an `on` attribute that no
  /// script has reached, in tree order. Without the page's `EventHandlerAttributeChecking`,
  /// only the body's and frameset's can tell, so it looks at no other element.
  func readParserEventHandlerAttributes() {
    guard let document = host.document else { return }
    let dom = host.tree.dom
    let elements =
      host.eventHandlerAttributes == nil
      ? windowHandlerElements(of: document) : dom.descendants(of: document)
    let unreached = elements.filter { element in
      existingHandle(for: element) == nil && dom.namespaceURI(of: element) == .htmlNamespace
        && dom.attributes(of: element).contains { $0.localName.hasPrefix("on") }
    }
    for element in unreached {
      shared.invokeMethod("wrap", withArguments: [handle(for: element)])
    }
  }

  /// The body and frameset elements where the parser puts them: the root element's children.
  private func windowHandlerElements(of document: NodeID) -> [NodeID] {
    let dom = host.tree.dom
    return dom.children(of: document).flatMap { dom.children(of: $0) }.filter { child in
      ["body", "frameset"].contains(dom.localName(of: child))
    }
  }
}
