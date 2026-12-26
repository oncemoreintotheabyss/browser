extension DOMTree {
  /// The data of a text node, CDATA section, comment, or processing
  /// instruction, or nil for any other kind of node.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-data
  public func data(of node: NodeID) -> String? {
    let row = self.row(of: node)
    guard row.kind.isCharacterData else { return nil }
    return characterData[Int(row.payload)]
  }

  /// Replaces the data of a text node, CDATA section, comment, or processing
  /// instruction. Does nothing for any other kind of node.
  ///
  /// https://dom.spec.whatwg.org/#concept-cd-replace
  public mutating func setData(_ data: String, of node: NodeID) {
    let row = self.row(of: node)
    guard row.kind.isCharacterData else { return }
    characterDataChanged(node)
    characterData[Int(row.payload)] = data
  }

  /// Records that the data of `node` is about to change. Every change to
  /// character data calls it first.
  mutating func characterDataChanged(_ node: NodeID) {
    mutationCount &+= 1
    guard recordsChanges else { return }
    let oldValue = characterData[Int(row(of: node).payload)]
    changes.append(.characterDataChanged(node, oldValue: oldValue))
  }
}
