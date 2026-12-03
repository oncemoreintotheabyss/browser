extension DOMTree {
  /// Creates a comment.
  ///
  /// https://dom.spec.whatwg.org/#create-a-comment-node
  public mutating func createComment(_ data: String, in document: NodeID) -> NodeID {
    addCharacterData(kind: .comment, data: data, document: document)
  }
}
