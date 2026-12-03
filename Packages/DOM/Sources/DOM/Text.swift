extension DOMTree {
  /// Creates a text node.
  ///
  /// https://dom.spec.whatwg.org/#create-a-text-node
  public mutating func createTextNode(_ data: String, in document: NodeID) -> NodeID {
    addCharacterData(kind: .text, data: data, document: document)
  }
}
