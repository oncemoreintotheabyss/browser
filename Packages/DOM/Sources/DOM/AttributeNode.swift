import Infra

/// The data of one `Attr` node. See ``AttributeNodeID`` and the package's
/// `AGENT.md`, "Attr nodes are a side table".
struct AttributeNodeRecord: Sendable {
  /// The element whose attribute list holds this attribute, or nil.
  var ownerElement: NodeID?
  /// The node document while there is no owner element. An attached
  /// attribute's node document is its element's.
  var document: NodeID
  /// The attribute. While there is an owner element, only the namespace and
  /// local name here are kept current: the element's attribute list holds the
  /// rest, so the common attribute paths never look here.
  var attribute: Attribute
}

extension DOMTree {
  /// Creates an attribute with no element, as `Document.createAttribute()`
  /// does: in an HTML document the name is lowercased first.
  ///
  /// Throws `invalidCharacter` when `localName` is not a valid attribute name.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-createattribute
  public mutating func createAttribute(
    _ localName: String,
    in document: NodeID
  ) throws(DOMError) -> AttributeNodeID {
    guard NameValidation.isValidAttributeLocalName(localName) else { throw .invalidCharacter }
    let nodeDocument = nodeDocument(of: document)
    let name = isHTMLDocument(nodeDocument) ? localName.asciiLowercased() : localName
    return addAttributeNode(Attribute(localName: name, value: ""), document: nodeDocument)
  }

  /// Creates an attribute with no element, as `Document.createAttributeNS()`
  /// does.
  ///
  /// Throws `invalidCharacter` when `qualifiedName` is not valid, and
  /// `namespace` when its prefix and `namespace` do not go together.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-createattributens
  public mutating func createAttribute(
    qualifiedName: String,
    namespace: String?,
    in document: NodeID
  ) throws(DOMError) -> AttributeNodeID {
    let name = try ExpandedName(
      validating: qualifiedName,
      namespace: namespace,
      context: .attribute
    )
    let attribute = Attribute(
      localName: name.localName,
      value: "",
      namespace: name.namespace,
      prefix: name.prefix
    )
    return addAttributeNode(attribute, document: nodeDocument(of: document))
  }

  /// The namespace, prefix, local name, and value of `attribute`.
  ///
  /// https://dom.spec.whatwg.org/#interface-attr
  public func attribute(of attribute: AttributeNodeID) -> Attribute {
    let record = attributeNodes[Int(attribute.index)]
    guard let owner = record.ownerElement, let payload = elementPayload(of: owner),
      let index = attributeIndex(
        localName: record.attribute.localName,
        namespace: record.attribute.namespace,
        of: owner
      )
    else { return record.attribute }
    return attributeSlot(index, ofElementAt: payload)
  }

  /// The element whose attribute `attribute` is, or nil, as
  /// `Attr.ownerElement` returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-attr-ownerelement
  public func ownerElement(of attribute: AttributeNodeID) -> NodeID? {
    attributeNodes[Int(attribute.index)].ownerElement
  }

  /// The node document of `attribute`: its element's when it has one.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-document
  public func nodeDocument(of attribute: AttributeNodeID) -> NodeID {
    let record = attributeNodes[Int(attribute.index)]
    guard let owner = record.ownerElement else { return record.document }
    return nodeDocument(of: owner)
  }

  /// Sets the value of `attribute`, as `Attr.value` does: when it has an
  /// element, the element's attribute changes, and the change is recorded.
  ///
  /// https://dom.spec.whatwg.org/#set-an-existing-attribute-value
  public mutating func setValue(_ value: String, of attribute: AttributeNodeID) {
    let record = attributeNodes[Int(attribute.index)]
    guard let owner = record.ownerElement, let payload = elementPayload(of: owner),
      let index = attributeIndex(
        localName: record.attribute.localName,
        namespace: record.attribute.namespace,
        of: owner
      )
    else {
      attributeNodes[Int(attribute.index)].attribute.value = value
      return
    }
    changeAttribute(at: index, of: owner, payload: payload, to: value)
  }

  /// Adds the record of an attribute with no element.
  mutating func addAttributeNode(_ attribute: Attribute, document: NodeID) -> AttributeNodeID {
    precondition(
      attributeNodes.count < Int(UInt32.max),
      "a DOMTree holds at most 2^32 - 1 Attr nodes"
    )
    attributeNodes.append(
      AttributeNodeRecord(ownerElement: nil, document: document, attribute: attribute)
    )
    return AttributeNodeID(index: UInt32(attributeNodes.count - 1))
  }
}
