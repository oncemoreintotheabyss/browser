/// A document's origin. Two origins are the same origin exactly when they are
/// equal: tuple origins compare by their serialization, which is canonical,
/// and an opaque origin is equal only to a copy of itself.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#concept-origin
public enum DocumentOrigin: Sendable, Hashable {
  /// A tuple origin (scheme, host, port), serialized:
  /// `https://example.com:8080`.
  case tuple(String)
  /// An opaque origin.
  case opaque(OpaqueOriginID)

  /// The origin's serialization: the tuple's, or `null` for an opaque origin.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#ascii-serialisation-of-an-origin
  public var serialized: String {
    switch self {
    case .opaque: "null"
    case .tuple(let serialization): serialization
    }
  }
}

extension DOMTree {
  /// The origin of `node`'s node document: a new opaque origin until set.
  /// Any node stands for its node document.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-origin
  public func origin(of node: NodeID) -> DocumentOrigin {
    documents[Int(row(of: nodeDocument(of: node)).payload)].origin
  }

  /// Sets the origin of `document` to a new origin object, whose domain is
  /// null, even when `origin` is the same origin as another document's. Does
  /// nothing when `document` is not a document. To share another document's
  /// origin, use ``inheritOrigin(from:into:)``.
  ///
  /// https://dom.spec.whatwg.org/#concept-document-origin
  public mutating func setOrigin(_ origin: DocumentOrigin, of document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    documents[Int(row.payload)].origin = origin
    documents[Int(row.payload)].originIdentity = OriginIdentity()
  }

  /// Gives `document` the origin of `source`'s node document: the same origin
  /// object, so a domain set later through either is the other's too, as for
  /// an `about:blank` or `srcdoc` document and its creator. Does nothing when
  /// `document` is not a document.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#determining-the-origin
  public mutating func inheritOrigin(from source: NodeID, into document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    let sourceRecord = documents[Int(self.row(of: nodeDocument(of: source)).payload)]
    documents[Int(row.payload)].origin = sourceRecord.origin
    documents[Int(row.payload)].originIdentity = sourceRecord.originIdentity
  }
}
