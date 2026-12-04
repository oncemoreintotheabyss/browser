/// The three ways an element's attribute list changes. Every public attribute
/// method goes through one of them, so what has to happen on every change
/// (the ID index, and recording it) happens in one place.
///
/// https://dom.spec.whatwg.org/#concept-element-attributes-change
extension DOMTree {
  /// Gives the attribute at `index` of the element record at `payload` a new
  /// value.
  mutating func changeAttribute(at index: Int, of element: NodeID, payload: Int, to value: String) {
    let attribute = attributeSlot(index, ofElementAt: payload)
    attributeSlots[Int(elements[payload].attributeStart) + index].value = value
    indexIDChange(
      of: element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      from: attribute.value,
      to: value
    )
    attributeSet(
      element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      oldValue: attribute.value
    )
  }

  /// Adds `attribute` at the end of the attribute list of the element record at
  /// `payload`.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attributes-append
  mutating func appendAttribute(_ attribute: Attribute, to element: NodeID, payload: Int) {
    appendAttributeSlot(attribute, toElementAt: payload)
    indexIDChange(
      of: element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      from: nil,
      to: attribute.value
    )
    attributeSet(
      element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      oldValue: nil
    )
  }

  /// Removes the attribute at `index` of the element record at `payload` and
  /// returns it.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attributes-remove
  mutating func removeAttribute(at index: Int, of element: NodeID, payload: Int) -> Attribute {
    let attribute = removeAttributeSlot(at: index, ofElementAt: payload)
    indexIDChange(
      of: element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      from: attribute.value,
      to: nil
    )
    attributeRemoved(attribute, from: element)
    detachAttributeNode(for: attribute, removedFrom: element)
    return attribute
  }

  /// Puts `attribute`, which has the same namespace and local name, in place of
  /// the attribute at `index` of the element record at `payload`.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attributes-replace
  mutating func replaceAttribute(
    at index: Int,
    of element: NodeID,
    payload: Int,
    with attribute: Attribute
  ) {
    let old = attributeSlot(index, ofElementAt: payload)
    attributeSlots[Int(elements[payload].attributeStart) + index] = attribute
    indexIDChange(
      of: element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      from: old.value,
      to: attribute.value
    )
    attributeSet(
      element,
      localName: attribute.localName,
      namespace: attribute.namespace,
      oldValue: old.value
    )
  }
}
