import Infra

/// The `Text` methods beyond `CharacterData`'s: splitting a text node in two,
/// and reading the run of text nodes it belongs to.
extension DOMTree {
  /// Splits the text node or CDATA section `node` at `offset`, in UTF-16 code
  /// units, as `Text.splitText()` does: `node` keeps the data before the
  /// offset, and a new text node holding the rest is returned, inserted right
  /// after `node` when it has a parent. Nil when `node` is not a text node or
  /// a CDATA section.
  ///
  /// Records the insertion, then the change to `node`'s data.
  ///
  /// Throws `indexSize` when `offset` is negative or past the end.
  ///
  /// https://dom.spec.whatwg.org/#concept-text-split
  public mutating func splitText(_ node: NodeID, at offset: Int) throws(DOMError) -> NodeID? {
    guard kind(of: node).isText, let data = data(of: node) else { return nil }
    let length = try codeUnitCount(of: data, offset: offset, count: -1)
    let rest = data.codeUnitSubstring(from: offset, length: length)
    let newNode = createTextNode(rest, in: node)
    if let parent = parent(of: node) {
      let next = nextSibling(of: node)
      insertUnchecked(newNode, into: parent, before: next)
    }
    try replaceData(of: node, offset: offset, count: -1, with: "")
    return newNode
  }

  /// The data of `node` and of the text nodes and CDATA sections right
  /// before and after it, in tree order, as `Text.wholeText` returns it. Nil
  /// when `node` is not a text node or a CDATA section.
  ///
  /// https://dom.spec.whatwg.org/#dom-text-wholetext
  public func wholeText(of node: NodeID) -> String? {
    guard kind(of: node).isText else { return nil }
    var first = node
    while let previous = previousSibling(of: first), kind(of: previous).isText {
      first = previous
    }
    var whole = ""
    var current: NodeID? = first
    while let text = current, kind(of: text).isText {
      whole += data(of: text) ?? ""
      current = nextSibling(of: text)
    }
    return whole
  }
}
