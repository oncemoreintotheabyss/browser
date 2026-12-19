import Infra

/// `Element.insertAdjacentElement()` and `insertAdjacentText()`: inserting
/// before, at the start of, at the end of, or after an element.
extension DOMTree {
  /// Inserts `element` at `position` relative to `target`, as
  /// `Element.insertAdjacentElement()` does, and returns it: "beforebegin",
  /// "afterbegin", "beforeend", or "afterend", in any ASCII case. Nil, and
  /// nothing inserted, for "beforebegin" and "afterend" when `target` has no
  /// parent.
  ///
  /// Throws `syntax` for any other position, and `hierarchyRequest` when the
  /// result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-insertadjacentelement
  @discardableResult
  public mutating func insertAdjacentElement(
    _ element: NodeID,
    position: String,
    relativeTo target: NodeID
  ) throws(DOMError) -> NodeID? {
    try insertAdjacent(element, position: position, relativeTo: target)
  }

  /// Inserts a new text node holding `data` at `position` relative to
  /// `target`, as `Element.insertAdjacentText()` does. See
  /// ``insertAdjacentElement(_:position:relativeTo:)``.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-insertadjacenttext
  public mutating func insertAdjacentText(
    _ data: String,
    position: String,
    relativeTo target: NodeID
  ) throws(DOMError) {
    let text = createTextNode(data, in: target)
    _ = try insertAdjacent(text, position: position, relativeTo: target)
  }

  /// https://dom.spec.whatwg.org/#insert-adjacent
  private mutating func insertAdjacent(
    _ node: NodeID,
    position: String,
    relativeTo target: NodeID
  ) throws(DOMError) -> NodeID? {
    switch position.asciiLowercased() {
    case "beforebegin":
      guard let parent = parent(of: target) else { return nil }
      return try insert(node, into: parent, before: target)
    case "afterbegin":
      let first = firstChild(of: target)
      return try insert(node, into: target, before: first)
    case "beforeend":
      return try insert(node, into: target, before: nil)
    case "afterend":
      guard let parent = parent(of: target) else { return nil }
      let next = nextSibling(of: target)
      return try insert(node, into: parent, before: next)
    default:
      throw .syntax
    }
  }
}
