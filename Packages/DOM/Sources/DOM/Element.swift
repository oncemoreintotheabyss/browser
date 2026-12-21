import Infra

/// The data only element nodes have.
struct ElementRecord: Sendable {
  var namespace: String?
  var prefix: String?
  var localName: String
  /// Where this element's attributes start in the tree's `attributeSlots`,
  /// and how many there are. See `AttributeSlots.swift`.
  var attributeStart: UInt32 = 0
  var attributeCount: UInt32 = 0

  var qualifiedName: String {
    guard let prefix else { return localName }
    return "\(prefix):\(localName)"
  }
}

extension DOMTree {
  /// Creates an element without checking or changing its name, as a parser
  /// does.
  ///
  /// https://dom.spec.whatwg.org/#concept-create-element
  public mutating func createElement(
    localName: String,
    namespace: String?,
    prefix: String? = nil,
    in document: NodeID
  ) -> NodeID {
    let element: NodeID
    if let reused = reuseRow(kind: .element, document: document) {
      elements[Int(rows[Int(reused.row)].payload)] = ElementRecord(
        namespace: namespace,
        prefix: prefix,
        localName: localName
      )
      element = reused
    } else {
      // Built in place rather than through `addElement`: passing the record
      // through a call made building every element measurably slower.
      elements.append(ElementRecord(namespace: namespace, prefix: prefix, localName: localName))
      element = addNode(kind: .element, document: document, payload: elements.count - 1)
    }
    // Counting first is cheaper than comparing strings, and rules out nearly
    // every element.
    if localName.utf8.count == 8, localName == "template", namespace == .htmlNamespace {
      establishTemplateContents(of: element)
    }
    return element
  }

  /// Creates an element, as `Document.createElement()` does: in an HTML
  /// document the name is lowercased and the element is in the HTML namespace.
  ///
  /// Throws `invalidCharacter` when `localName` is not a valid element name.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-createelement
  public mutating func createElement(
    _ localName: String,
    in document: NodeID
  ) throws(DOMError) -> NodeID {
    guard NameValidation.isValidElementLocalName(localName) else { throw .invalidCharacter }
    let document = nodeDocument(of: document)
    let isHTML = isHTMLDocument(document)
    let isXHTML = contentType(of: document) == "application/xhtml+xml"
    return createElement(
      localName: isHTML ? localName.asciiLowercased() : localName,
      namespace: isHTML || isXHTML ? .htmlNamespace : nil,
      in: document
    )
  }

  /// Creates an element, as `Document.createElementNS()` does.
  ///
  /// Throws `invalidCharacter` when `qualifiedName` is not valid, and
  /// `namespace` when its prefix and `namespace` do not go together.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-createelementns
  public mutating func createElement(
    qualifiedName: String,
    namespace: String?,
    in document: NodeID
  ) throws(DOMError) -> NodeID {
    let name = try ExpandedName(validating: qualifiedName, namespace: namespace, context: .element)
    return createElement(
      localName: name.localName,
      namespace: name.namespace,
      prefix: name.prefix,
      in: document
    )
  }

  /// The local name of the element `node`, or nil when it is not an element.
  public func localName(of node: NodeID) -> String? {
    // Read the one field in place: copying the whole record out first would
    // retain and release every string and the attribute list in it.
    let row = self.row(of: node)
    guard row.kind == .element else { return nil }
    return elements[Int(row.payload)].localName
  }

  /// The namespace of the element `node`. Nil when it has none or when `node`
  /// is not an element.
  public func namespaceURI(of node: NodeID) -> String? {
    let row = self.row(of: node)
    guard row.kind == .element else { return nil }
    return elements[Int(row.payload)].namespace
  }

  /// The namespace prefix of the element `node`. Nil when it has none or when
  /// `node` is not an element.
  public func prefix(of node: NodeID) -> String? {
    let row = self.row(of: node)
    guard row.kind == .element else { return nil }
    return elements[Int(row.payload)].prefix
  }

  /// The qualified name of the element `node`, uppercased when it is an HTML
  /// element in an HTML document. Nil when `node` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#element-html-uppercased-qualified-name
  public func tagName(of node: NodeID) -> String? {
    guard let record = elementRecord(of: node) else { return nil }
    let qualifiedName = record.qualifiedName
    return isHTMLElementInHTMLDocument(node) ? qualifiedName.asciiUppercased() : qualifiedName
  }

  /// Whether `node` is in the HTML namespace and its node document is an HTML
  /// document: the condition under which names are matched case-insensitively.
  func isHTMLElementInHTMLDocument(_ node: NodeID) -> Bool {
    elementRecord(of: node)?.namespace == .htmlNamespace && isHTMLDocument(nodeDocument(of: node))
  }

  func elementRecord(of node: NodeID) -> ElementRecord? {
    let row = self.row(of: node)
    guard row.kind == .element else { return nil }
    return elements[Int(row.payload)]
  }
}
