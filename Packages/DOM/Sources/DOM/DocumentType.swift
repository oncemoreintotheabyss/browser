/// The data only doctype nodes have.
struct DocumentTypeRecord: Sendable {
  var name: String
  var publicID: String
  var systemID: String
}

extension DOMTree {
  /// Creates a doctype without checking its name, as a parser does.
  ///
  /// https://dom.spec.whatwg.org/#create-a-doctype
  public mutating func createDocumentType(
    name: String,
    publicID: String = "",
    systemID: String = "",
    in document: NodeID
  ) -> NodeID {
    documentTypes.append(DocumentTypeRecord(name: name, publicID: publicID, systemID: systemID))
    return addNode(kind: .documentType, document: document, payload: documentTypes.count - 1)
  }

  /// Creates a doctype, as `DOMImplementation.createDocumentType()` does.
  ///
  /// Throws `invalidCharacter` when `name` contains ASCII whitespace, a null
  /// character, or `>`.
  ///
  /// https://dom.spec.whatwg.org/#dom-domimplementation-createdocumenttype
  public mutating func createDocumentType(
    validating name: String,
    publicID: String = "",
    systemID: String = "",
    in document: NodeID
  ) throws(DOMError) -> NodeID {
    guard NameValidation.isValidDoctypeName(name) else { throw .invalidCharacter }
    return createDocumentType(name: name, publicID: publicID, systemID: systemID, in: document)
  }

  /// The name of the doctype `node`, or nil when it is not a doctype.
  public func name(of node: NodeID) -> String? {
    documentTypeRecord(of: node)?.name
  }

  /// The public ID of the doctype `node`, or nil when it is not a doctype.
  public func publicID(of node: NodeID) -> String? {
    documentTypeRecord(of: node)?.publicID
  }

  /// The system ID of the doctype `node`, or nil when it is not a doctype.
  public func systemID(of node: NodeID) -> String? {
    documentTypeRecord(of: node)?.systemID
  }

  func documentTypeRecord(of node: NodeID) -> DocumentTypeRecord? {
    let row = rows[Int(node.row)]
    guard row.kind == .documentType else { return nil }
    return documentTypes[Int(row.payload)]
  }
}
