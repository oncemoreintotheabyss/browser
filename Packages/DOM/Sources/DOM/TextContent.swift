extension DOMTree {
  /// The `textContent` of `node`: for an element or document fragment, the
  /// data of every text node and CDATA section among its descendants, in tree
  /// order; for a node that holds character data, that data; for a document or
  /// doctype, nil.
  ///
  /// https://dom.spec.whatwg.org/#get-text-content
  public func textContent(of node: NodeID) -> String? {
    switch kind(of: node) {
    case .cdataSection, .comment, .processingInstruction, .text:
      return data(of: node)
    case .document, .documentType:
      return nil
    case .documentFragment, .element:
      var content = ""
      var link = followingLink(node.row, within: node.row)
      while link != NodeID.noRow {
        let row = rows[Int(link)]
        if row.kind.isText { content += characterData[Int(row.payload)] }
        link = followingLink(link, within: node.row)
      }
      return content
    }
  }

  /// Sets the `textContent` of `node`: an element or document fragment has all
  /// its children replaced by one text node, or by nothing when `value` is
  /// empty; a node that holds character data has its data replaced; a document
  /// or doctype is left alone.
  ///
  /// https://dom.spec.whatwg.org/#set-text-content
  public mutating func setTextContent(_ value: String, of node: NodeID) {
    switch kind(of: node) {
    case .cdataSection, .comment, .processingInstruction, .text:
      setData(value, of: node)
    case .document, .documentType:
      return
    case .documentFragment, .element:
      // https://dom.spec.whatwg.org/#string-replace-all
      let text = value.isEmpty ? nil : createTextNode(value, in: nodeDocument(of: node))
      replaceAllUnchecked(with: text, within: node)
    }
  }
}
