extension DOMTree {
  /// The URL of `node`'s node document, serialized: `about:blank` until set.
  /// Any node stands for its node document. This package stores the string
  /// and never parses it; code that needs its parts parses it with WebURL.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-url
  public func url(of node: NodeID) -> String {
    documents[Int(row(of: nodeDocument(of: node)).payload)].url
  }

  /// Sets the URL of `document`. Does nothing when it is not a document.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-url
  public mutating func setURL(_ url: String, of document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    documents[Int(row.payload)].url = url
  }

  /// The name of the encoding of `node`'s node document: `UTF-8` until set.
  /// Any node stands for its node document. This is what `characterSet`
  /// returns.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-encoding
  public func encodingName(of node: NodeID) -> String {
    documents[Int(row(of: nodeDocument(of: node)).payload)].encodingName
  }

  /// Sets the name of the encoding of `document`. Does nothing when it is not
  /// a document.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-encoding
  public mutating func setEncodingName(_ name: String, of document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    documents[Int(row.payload)].encodingName = name
  }
}
