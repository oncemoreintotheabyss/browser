extension DOMTree {
  /// The data of a text node, CDATA section, comment, or processing
  /// instruction, or nil for any other kind of node.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-data
  public func data(of node: NodeID) -> String? {
    let row = rows[Int(node.row)]
    guard row.kind.isCharacterData else { return nil }
    return characterData[Int(row.payload)]
  }

  /// Replaces the data of a text node, CDATA section, comment, or processing
  /// instruction. Does nothing for any other kind of node.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-replace
  public mutating func setData(_ data: String, of node: NodeID) {
    let row = rows[Int(node.row)]
    guard row.kind.isCharacterData else { return }
    characterData[Int(row.payload)] = data
  }

  /// Adds a row for a new node that holds character data.
  mutating func addCharacterData(kind: NodeKind, data: String, document: NodeID) -> NodeID {
    characterData.append(data)
    return addNode(kind: kind, document: document, payload: characterData.count - 1)
  }
}
