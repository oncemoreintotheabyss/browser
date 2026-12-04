/// Adding a node with the data only its kind has. Each takes a row that
/// ``DOMTree/reclaim(keeping:)`` freed, with its slot in the side array, when
/// there is one, and appends otherwise.
extension DOMTree {
  mutating func addElement(_ record: ElementRecord, document: NodeID) -> NodeID {
    if let node = reuseRow(kind: .element, document: document) {
      elements[Int(rows[Int(node.row)].payload)] = record
      return node
    }
    elements.append(record)
    return addNode(kind: .element, document: document, payload: elements.count - 1)
  }

  /// Adds a row for a new node that holds character data.
  mutating func addCharacterData(kind: NodeKind, data: String, document: NodeID) -> NodeID {
    if let node = reuseRow(kind: kind, document: document) {
      characterData[Int(rows[Int(node.row)].payload)] = data
      return node
    }
    characterData.append(data)
    return addNode(kind: kind, document: document, payload: characterData.count - 1)
  }

  /// Adds a document, which is its own node document.
  mutating func addDocument(_ record: DocumentRecord) -> NodeID {
    if let node = reuseRow(kind: .document, document: nil) {
      documents[Int(rows[Int(node.row)].payload)] = record
      return node
    }
    documents.append(record)
    return addNode(kind: .document, document: nil, payload: documents.count - 1)
  }

  mutating func addDocumentType(_ record: DocumentTypeRecord, document: NodeID) -> NodeID {
    if let node = reuseRow(kind: .documentType, document: document) {
      documentTypes[Int(rows[Int(node.row)].payload)] = record
      return node
    }
    documentTypes.append(record)
    return addNode(kind: .documentType, document: document, payload: documentTypes.count - 1)
  }

  mutating func addDocumentFragment(document: NodeID) -> NodeID {
    reuseRow(kind: .documentFragment, document: document)
      ?? addNode(kind: .documentFragment, document: document)
  }
}
