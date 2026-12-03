extension DOMTree {
  /// Copies `node`, as `Node.cloneNode()` does. The copy has no parent and the
  /// same node document as `node`; with `subtree` it also has copies of all of
  /// `node`'s descendants. A copy of a document is a new document, and is the
  /// node document of the descendants copied with it.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-clonenode
  public mutating func clone(_ node: NodeID, subtree: Bool = false) -> NodeID {
    cloneUnchecked(node, into: nodeDocument(of: node), subtree: subtree)
  }

  /// Copies `node` for `document`, as `Document.importNode()` does. See
  /// ``clone(_:subtree:)``.
  ///
  /// Throws `notSupported` when `node` is a document.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-importnode
  public mutating func importNode(
    _ node: NodeID,
    into document: NodeID,
    subtree: Bool = false
  ) throws(DOMError) -> NodeID {
    guard kind(of: node) != .document else { throw .notSupported }
    return cloneUnchecked(node, into: document, subtree: subtree)
  }

  /// Walks the subtree with a loop rather than recursion: scripts can nest
  /// nodes far deeper than the stack is.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-clone
  private mutating func cloneUnchecked(
    _ node: NodeID,
    into document: NodeID,
    subtree: Bool
  ) -> NodeID {
    let copy = cloneSingleNode(node, into: document)
    guard subtree else { return copy }
    let document = kind(of: node) == .document ? copy : document
    var link = rows[Int(node.row)].firstChild
    var parentCopy = copy
    while link != NodeID.noRow {
      let childCopy = cloneSingleNode(NodeID(row: link), into: document)
      // The copy of a valid tree is a valid tree, so "append" cannot fail here.
      self.link(childCopy, into: parentCopy, before: nil)
      let firstChild = rows[Int(link)].firstChild
      if firstChild != NodeID.noRow {
        link = firstChild
        parentCopy = childCopy
        continue
      }
      while link != node.row, rows[Int(link)].nextSibling == NodeID.noRow {
        link = rows[Int(link)].parent
        parentCopy = parent(of: parentCopy) ?? copy
      }
      link = link == node.row ? NodeID.noRow : rows[Int(link)].nextSibling
    }
    return copy
  }

  /// https://dom.spec.whatwg.org/#clone-a-single-node
  private mutating func cloneSingleNode(_ node: NodeID, into document: NodeID) -> NodeID {
    let row = rows[Int(node.row)]
    switch row.kind {
    case .cdataSection, .comment, .text:
      return addCharacterData(
        kind: row.kind,
        data: characterData[Int(row.payload)],
        document: document
      )
    case .document:
      let record = documents[Int(row.payload)]
      return createDocument(language: record.language, contentType: record.contentType)
    case .documentFragment:
      return createDocumentFragment(in: document)
    case .documentType:
      let record = documentTypes[Int(row.payload)]
      return createDocumentType(
        name: record.name,
        publicID: record.publicID,
        systemID: record.systemID,
        in: document
      )
    case .element:
      elements.append(elements[Int(row.payload)])
      return addNode(kind: .element, document: document, payload: elements.count - 1)
    case .processingInstruction:
      return addProcessingInstruction(
        target: processingInstructionTargets[node.row] ?? "",
        data: characterData[Int(row.payload)],
        document: document
      )
    }
  }
}
