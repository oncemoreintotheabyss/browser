extension DOMTree {
  /// Creates an empty document fragment.
  ///
  /// https://dom.spec.whatwg.org/#create-a-document-fragment
  public mutating func createDocumentFragment(in document: NodeID) -> NodeID {
    addDocumentFragment(document: document)
  }
}
