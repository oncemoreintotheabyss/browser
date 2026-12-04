// The stack of open elements
// (https://html.spec.whatwg.org/multipage/parsing.html#the-stack-of-open-elements).
extension HTMLTreeBuilder {
  /// The bottommost node of the stack: the one most recently added.
  var currentNode: OpenElement? { openElements.last }

  func currentNodeIsHTML(_ name: String) -> Bool {
    openElements.last?.isHTML(name) ?? false
  }

  func currentNodeIsHTML(oneOf names: Set<String>) -> Bool {
    openElements.last?.isHTML(oneOf: names) ?? false
  }

  /// Whether an HTML element called `name` is anywhere on the stack.
  func hasOpenHTMLElement(_ name: String) -> Bool {
    openElements.contains { $0.isHTML(name) }
  }

  func stackIndex(of id: HTMLNodeID) -> Int? {
    openElements.lastIndex { $0.id == id }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#pop-the-current-node-off-the-stack-of-open-elements
  mutating func popCurrentNode() {
    guard let element = openElements.popLast() else { return }
    // The root of a fragment is the consumer's own node, not an element the parser opened.
    if element.id == .document { return }
    emit(.closeElement(element.id))
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#remove-an-element-from-the-stack-of-open-elements
  mutating func removeFromStack(_ id: HTMLNodeID) {
    guard let index = stackIndex(of: id) else { return }
    openElements.remove(at: index)
    emit(.closeElement(id))
  }

  /// Pops the current node until an HTML element called `name` has been popped.
  mutating func popUntilPopped(_ name: String) {
    while let element = openElements.last {
      popCurrentNode()
      if element.isHTML(name) { return }
    }
  }

  /// Pops the current node until an HTML element with one of `names` has been popped.
  mutating func popUntilPopped(oneOf names: Set<String>) {
    while let element = openElements.last {
      popCurrentNode()
      if element.isHTML(oneOf: names) { return }
    }
  }

  /// Pops the current node until the element `id` has been popped.
  mutating func popUntilPopped(_ id: HTMLNodeID) {
    while let element = openElements.last {
      popCurrentNode()
      if element.id == id { return }
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#generate-implied-end-tags
  mutating func generateImpliedEndTags(except excluded: String? = nil) {
    while let element = openElements.last,
      element.isHTML(oneOf: ElementNames.impliedEndTags),
      element.localName != excluded
    {
      popCurrentNode()
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#generate-all-implied-end-tags-thoroughly
  mutating func generateAllImpliedEndTagsThoroughly() {
    while currentNodeIsHTML(oneOf: ElementNames.thoroughlyImpliedEndTags) {
      popCurrentNode()
    }
  }
}
