extension DOMTree {
  /// The about base URL of `node`'s node document, serialized: nil until set.
  /// Whoever creates an `iframe` `srcdoc` document or an `about:blank`
  /// document sets it to its container's or creator's base URL; the fallback
  /// base URL reads it. Any node stands for its node document. This package
  /// stores the string and never parses it.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#concept-document-about-base-url
  public func aboutBaseURL(of node: NodeID) -> String? {
    documents[Int(row(of: nodeDocument(of: node)).payload)].aboutBaseURL
  }

  /// Sets the about base URL of `document`, or clears it with nil. Does
  /// nothing when it is not a document.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#concept-document-about-base-url
  public mutating func setAboutBaseURL(_ url: String?, of document: NodeID) {
    let row = self.row(of: document)
    guard row.kind == .document else { return }
    documents[Int(row.payload)].aboutBaseURL = url
  }
}
