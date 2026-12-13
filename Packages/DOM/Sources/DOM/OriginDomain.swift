extension DocumentOrigin {
  /// A tuple origin's scheme, the part of its serialization before `://`, or
  /// nil for an opaque origin.
  var scheme: Substring? {
    guard case .tuple(let serialization) = self else { return nil }
    return serialization.firstRange(of: "://").map { serialization[..<$0.lowerBound] }
  }

  /// Whether this origin, whose domain is `domain`, is same origin-domain with
  /// `other`, whose domain is `otherDomain`.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#same-origin-domain
  func isSameOriginDomain(
    domain: String?,
    as other: DocumentOrigin,
    otherDomain: String?
  ) -> Bool {
    if case .opaque = self { return self == other }
    if let domain, let otherDomain {
      return scheme == other.scheme && domain == otherDomain
    }
    return self == other && domain == nil && otherDomain == nil
  }
}

extension DOMTree {
  /// The domain of `node`'s node document's origin: null until
  /// `document.domain` sets it, and always null for an opaque origin. Any node
  /// stands for its node document.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#concept-origin-domain
  public func domain(of node: NodeID) -> String? {
    originDomains[documents[Int(row(of: nodeDocument(of: node)).payload)].originIdentity]
  }

  /// Sets the domain of `document`'s origin, a host serialized. Every document
  /// with the same origin object (one that inherited it, or a clone) has it
  /// too. Does nothing when `document` is not a document or its origin is
  /// opaque. The `document.domain` setter's checks are the caller's.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#dom-document-domain
  public mutating func setDomain(_ domain: String, of document: NodeID) {
    let row = self.row(of: document)
    let record = documents[Int(row.payload)]
    guard row.kind == .document, case .tuple = record.origin else { return }
    originDomains[record.originIdentity] = domain
  }

  /// Whether `node`'s node document's origin is same origin-domain with
  /// `other`'s, in `otherTree`: what cross-document script access checks.
  /// `==` on origins stays same origin.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#same-origin-domain
  public func isSameOriginDomain(
    _ node: NodeID,
    as other: NodeID,
    in otherTree: DOMTree
  ) -> Bool {
    origin(of: node).isSameOriginDomain(
      domain: domain(of: node),
      as: otherTree.origin(of: other),
      otherDomain: otherTree.domain(of: other)
    )
  }

  /// Whether two nodes' node documents in this tree are same origin-domain.
  public func isSameOriginDomain(_ node: NodeID, as other: NodeID) -> Bool {
    isSameOriginDomain(node, as: other, in: self)
  }
}
