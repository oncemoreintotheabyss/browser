/// Whether a document is an HTML document or an XML document. This changes how
/// some operations treat names: an HTML document lowercases the names it is
/// given and reports HTML element names in uppercase.
///
/// https://dom.spec.whatwg.org/#concept-document-type
public enum DocumentLanguage: Hashable, Sendable {
  case html
  case xml
}

/// The data only document nodes have.
struct DocumentRecord: Sendable {
  var language: DocumentLanguage
  var contentType: String
}

extension DOMTree {
  /// Creates an empty document.
  ///
  /// When `contentType` is nil it is `text/html` for an HTML document and
  /// `application/xml` for an XML document.
  ///
  /// https://dom.spec.whatwg.org/#concept-document
  public mutating func createDocument(
    language: DocumentLanguage,
    contentType: String? = nil
  ) -> NodeID {
    let defaultContentType = language == .html ? "text/html" : "application/xml"
    documents.append(
      DocumentRecord(language: language, contentType: contentType ?? defaultContentType)
    )
    return addNode(kind: .document, document: nil, payload: documents.count - 1)
  }

  /// Whether `document` is an HTML document, as opposed to an XML document.
  /// False when `document` is not a document.
  ///
  /// https://dom.spec.whatwg.org/#html-document
  public func isHTMLDocument(_ document: NodeID) -> Bool {
    documentRecord(of: document)?.language == .html
  }

  /// The content type of `document`, or nil when it is not a document.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-content-type
  public func contentType(of document: NodeID) -> String? {
    documentRecord(of: document)?.contentType
  }

  func documentRecord(of node: NodeID) -> DocumentRecord? {
    let row = rows[Int(node.row)]
    guard row.kind == .document else { return nil }
    return documents[Int(row.payload)]
  }
}
