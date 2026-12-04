extension DOMTree {
  /// Creates a CDATA section, as `Document.createCDATASection()` does.
  ///
  /// Throws `notSupported` when `document` is an HTML document, and
  /// `invalidCharacter` when `data` contains `]]>`.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-createcdatasection
  public mutating func createCDATASection(
    _ data: String,
    in document: NodeID
  ) throws(DOMError) -> NodeID {
    guard !isHTMLDocument(nodeDocument(of: document)) else { throw .notSupported }
    guard !data.contains("]]>") else { throw .invalidCharacter }
    return addCharacterData(kind: .cdataSection, data: data, document: document)
  }
}
