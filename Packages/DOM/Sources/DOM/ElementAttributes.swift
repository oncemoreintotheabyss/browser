extension DOMTree {
  /// The attributes of the element `node`, in the order they were added.
  /// Empty when `node` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attribute
  public func attributes(of node: NodeID) -> [Attribute] {
    guard let payload = elementPayload(of: node) else { return [] }
    return Array(attributeSlots(ofElementAt: payload))
  }

  /// The value of the first attribute whose qualified name is `qualifiedName`,
  /// as `Element.getAttribute()` returns it. An HTML element in an HTML
  /// document lowercases `qualifiedName` first.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-getattribute
  public func attribute(_ qualifiedName: String, of element: NodeID) -> String? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(qualifiedName: qualifiedName, of: element)
    else { return nil }
    return attributeSlot(index, ofElementAt: payload).value
  }

  /// The value of the attribute with this namespace and local name, as
  /// `Element.getAttributeNS()` returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-getattributens
  public func attribute(
    localName: String,
    namespace: String?,
    of element: NodeID
  ) -> String? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(localName: localName, namespace: namespace, of: element)
    else { return nil }
    return attributeSlot(index, ofElementAt: payload).value
  }

  /// Whether `element` has an attribute whose qualified name is
  /// `qualifiedName`, as `Element.hasAttribute()` reports it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-hasattribute
  public func hasAttribute(_ qualifiedName: String, of element: NodeID) -> Bool {
    attributeIndex(qualifiedName: qualifiedName, of: element) != nil
  }

  /// Sets an attribute's value, as `Element.setAttribute()` does. An HTML
  /// element in an HTML document lowercases `qualifiedName` first. Does
  /// nothing when `element` is not an element.
  ///
  /// Throws `invalidCharacter` when `qualifiedName` is not a valid attribute
  /// name.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-setattribute
  public mutating func setAttribute(
    _ qualifiedName: String,
    _ value: String,
    on element: NodeID
  ) throws(DOMError) {
    guard NameValidation.isValidAttributeLocalName(qualifiedName) else { throw .invalidCharacter }
    guard let payload = elementPayload(of: element) else { return }
    if let index = attributeIndex(qualifiedName: qualifiedName, of: element) {
      changeAttribute(at: index, of: element, payload: payload, to: value)
    } else {
      let localName =
        isHTMLElementInHTMLDocument(element) ? qualifiedName.asciiLowercased() : qualifiedName
      appendAttribute(Attribute(localName: localName, value: value), to: element, payload: payload)
    }
  }

  /// Sets an attribute's value, as `Element.setAttributeNS()` does. Does
  /// nothing when `element` is not an element.
  ///
  /// Throws `invalidCharacter` when `qualifiedName` is not valid, and
  /// `namespace` when its prefix and `namespace` do not go together.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-setattributens
  public mutating func setAttribute(
    qualifiedName: String,
    namespace: String?,
    value: String,
    on element: NodeID
  ) throws(DOMError) {
    let name = try ExpandedName(
      validating: qualifiedName,
      namespace: namespace,
      context: .attribute
    )
    setAttribute(
      Attribute(
        localName: name.localName,
        value: value,
        namespace: name.namespace,
        prefix: name.prefix
      ),
      on: element
    )
  }

  /// Sets an attribute's value without checking its name, as a parser does: an
  /// attribute with the same namespace and local name keeps its place and its
  /// prefix and takes the new value; otherwise `attribute` is added at the end.
  /// Does nothing when `element` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attributes-set-value
  public mutating func setAttribute(_ attribute: Attribute, on element: NodeID) {
    guard let payload = elementPayload(of: element) else { return }
    let existing = attributeIndex(
      localName: attribute.localName,
      namespace: attribute.namespace,
      of: element
    )
    if let existing {
      changeAttribute(at: existing, of: element, payload: payload, to: attribute.value)
    } else {
      appendAttribute(attribute, to: element, payload: payload)
    }
  }

  /// Removes the first attribute whose qualified name is `qualifiedName`, as
  /// `Element.removeAttribute()` does, and returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-removeattribute
  @discardableResult
  public mutating func removeAttribute(
    _ qualifiedName: String,
    from element: NodeID
  ) -> Attribute? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(qualifiedName: qualifiedName, of: element)
    else { return nil }
    return removeAttribute(at: index, of: element, payload: payload)
  }

  /// Removes the attribute with this namespace and local name, as
  /// `Element.removeAttributeNS()` does, and returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-removeattributens
  @discardableResult
  public mutating func removeAttribute(
    localName: String,
    namespace: String?,
    from element: NodeID
  ) -> Attribute? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(localName: localName, namespace: namespace, of: element)
    else { return nil }
    return removeAttribute(at: index, of: element, payload: payload)
  }

  /// https://dom.spec.whatwg.org/#concept-element-attributes-get-by-name
  private func attributeIndex(qualifiedName: String, of element: NodeID) -> Int? {
    guard let payload = elementPayload(of: element) else { return nil }
    let name =
      isHTMLElementInHTMLDocument(element) ? qualifiedName.asciiLowercased() : qualifiedName
    let attributes = attributeSlots(ofElementAt: payload)
    let index = attributes.firstIndex { $0.qualifiedName == name }
    return index.map { $0 - attributes.startIndex }
  }

  /// https://dom.spec.whatwg.org/#concept-element-attributes-get-by-namespace
  private func attributeIndex(
    localName: String,
    namespace: String?,
    of element: NodeID
  ) -> Int? {
    guard let payload = elementPayload(of: element) else { return nil }
    let namespace = namespace == "" ? nil : namespace
    let attributes = attributeSlots(ofElementAt: payload)
    let index = attributes.firstIndex { $0.localName == localName && $0.namespace == namespace }
    return index.map { $0 - attributes.startIndex }
  }

  /// Where in `elements` the record of the element `node` is, or nil when
  /// `node` is not an element.
  func elementPayload(of node: NodeID) -> Int? {
    let row = self.row(of: node)
    return row.kind == .element ? Int(row.payload) : nil
  }
}
