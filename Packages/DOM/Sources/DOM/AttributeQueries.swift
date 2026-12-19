import Infra

/// The `Element` attribute methods that work on names alone.
extension DOMTree {
  /// Adds or removes the attribute whose qualified name is `qualifiedName`, as
  /// `Element.toggleAttribute()` does, and returns whether it is there
  /// afterwards. With `force`, only adds (true) or only removes (false). An
  /// HTML element in an HTML document lowercases `qualifiedName` first. Does
  /// nothing, and returns false, when `element` is not an element.
  ///
  /// Throws `invalidCharacter` when `qualifiedName` is not a valid attribute
  /// name.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-toggleattribute
  @discardableResult
  public mutating func toggleAttribute(
    _ qualifiedName: String,
    force: Bool? = nil,
    on element: NodeID
  ) throws(DOMError) -> Bool {
    guard NameValidation.isValidAttributeLocalName(qualifiedName) else { throw .invalidCharacter }
    guard let payload = elementPayload(of: element) else { return false }
    guard let index = attributeIndex(qualifiedName: qualifiedName, of: element) else {
      guard force ?? true else { return false }
      let localName =
        isHTMLElementInHTMLDocument(element) ? qualifiedName.asciiLowercased() : qualifiedName
      appendAttribute(Attribute(localName: localName, value: ""), to: element, payload: payload)
      return true
    }
    guard !(force ?? false) else { return true }
    _ = removeAttribute(at: index, of: element, payload: payload)
    return false
  }

  /// The qualified names of the attributes of `element`, in order, as
  /// `Element.getAttributeNames()` returns them. Empty when `element` is not
  /// an element.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-getattributenames
  public func attributeNames(of element: NodeID) -> [String] {
    guard let payload = elementPayload(of: element) else { return [] }
    return attributeSlots(ofElementAt: payload).map(\.qualifiedName)
  }

  /// Whether `element` has any attributes, as `Element.hasAttributes()`
  /// reports it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-hasattributes
  public func hasAttributes(_ element: NodeID) -> Bool {
    guard let payload = elementPayload(of: element) else { return false }
    return elements[payload].attributeCount > 0
  }
}
