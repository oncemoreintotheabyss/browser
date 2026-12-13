/// Whether a document is an HTML document or an XML document. This changes how
/// some operations treat names: an HTML document lowercases the names it is
/// given and reports HTML element names in uppercase.
///
/// https://dom.spec.whatwg.org/#concept-document-type
public enum DocumentLanguage: Hashable, Sendable {
  case html
  case xml
}

/// A document's rendering mode, which the HTML parser sets from the doctype.
/// Within this package it only changes how class names are compared.
///
/// https://dom.spec.whatwg.org/#concept-document-mode
public enum DocumentMode: Hashable, Sendable {
  case limitedQuirks
  case noQuirks
  case quirks
}

/// The data only document nodes have.
struct DocumentRecord: Sendable {
  var language: DocumentLanguage
  var contentType: String
  /// The document's URL, serialized. DOM never parses it.
  var url = "about:blank"
  /// The name of the document's encoding.
  var encodingName = "UTF-8"
  /// The document's about base URL, serialized, or nil. DOM never parses it.
  var aboutBaseURL: String?
  var origin = DocumentOrigin.opaque(OpaqueOriginID())
  /// Which origin object the document has. Its domain is the tree's
  /// `originDomains` entry for it, shared by every document with the same
  /// identity.
  var originIdentity = OriginIdentity()
  var mode = DocumentMode.noQuirks
  /// The row of this document's inert template document, once one is needed.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#associated-inert-template-document
  var inertTemplateDocument = NodeID.noRow
  /// Whether this document was made to own template contents. Such a document
  /// owns the contents of its own templates.
  var isInertTemplateDocument = false

  /// The record for a copy of this document: the same language, content type,
  /// URL, encoding, origin (the same origin object, so the same domain), and
  /// mode, and no inert template document of its own yet.
  ///
  /// https://dom.spec.whatwg.org/#clone-a-single-node
  var copied: DocumentRecord {
    DocumentRecord(
      language: language,
      contentType: contentType,
      url: url,
      encodingName: encodingName,
      origin: origin,
      originIdentity: originIdentity,
      mode: mode
    )
  }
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
    return addDocument(
      DocumentRecord(language: language, contentType: contentType ?? defaultContentType)
    )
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

  /// The mode of `document`, or nil when it is not a document. A new
  /// document's mode is `noQuirks`.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-mode
  public func mode(of document: NodeID) -> DocumentMode? {
    documentRecord(of: document)?.mode
  }

  /// Sets the mode of `document`. Does nothing when it is not a document.
  public mutating func setMode(_ mode: DocumentMode, of document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    documents[Int(row.payload)].mode = mode
  }

  func documentRecord(of node: NodeID) -> DocumentRecord? {
    let row = self.row(of: node)
    guard row.kind == .document else { return nil }
    return documents[Int(row.payload)]
  }
}
