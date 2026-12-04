/// A piece of one text node's data inside a range: the node, and which of
/// its UTF-16 code units.
public struct TextPart: Sendable, Hashable {
  public var node: NodeID
  public var range: Range<Int>

  public init(node: NodeID, range: Range<Int>) {
    self.node = node
    self.range = range
  }
}

extension DOMTree {
  /// The text in `range`, as the `Range` stringifier gives it: the parts of
  /// the start and end nodes inside it when they are text, and the whole
  /// data of every text node contained in it, in tree order.
  ///
  /// https://dom.spec.whatwg.org/#dom-range-stringifier
  public func string(of range: StaticRange) -> String {
    textParts(in: range).map { part in
      let units = Array(data(of: part.node)?.utf16 ?? "".utf16)
      return String(decoding: units[part.range], as: UTF16.self)
    }
    .joined()
  }

  /// The text nodes in `range` and which of their code units are in it, in
  /// tree order: the steps of the `Range` stringifier, kept as parts. A part
  /// may be empty.
  ///
  /// https://dom.spec.whatwg.org/#dom-range-stringifier
  public func textParts(in range: StaticRange) -> [TextPart] {
    let start = range.start
    let end = range.end
    // "If this's start node is this's end node and it is a Text node, then
    // return the substring of that Text node's data beginning at this's
    // start offset and ending at this's end offset."
    if start.node == end.node, isText(start.node) {
      let lower = min(start.offset, end.offset)
      return [TextPart(node: start.node, range: clamped(lower..<end.offset, to: start.node))]
    }
    var parts: [TextPart] = []
    // "If this's start node is a Text node, then append the substring of
    // that node's data from this's start offset until the end to s."
    if isText(start.node) {
      let length = length(of: start.node)
      parts.append(TextPart(node: start.node, range: min(start.offset, length)..<length))
    }
    // "Append the concatenation of the data of all Text nodes that are
    // contained in this, in tree order, to s."
    var next = following(start.node)
    while let node = next, node != end.node,
      position(of: BoundaryPoint(node: node, offset: 0), relativeTo: end) == .before
    {
      if isText(node), isContained(node, in: range) {
        parts.append(TextPart(node: node, range: 0..<length(of: node)))
      }
      next = following(node)
    }
    // "If this's end node is a Text node, then append the substring of that
    // node's data from its start until this's end offset to s."
    if isText(end.node) {
      parts.append(TextPart(node: end.node, range: clamped(0..<end.offset, to: end.node)))
    }
    return parts
  }

  /// Whether `node` is contained in `range`: in the same tree, with
  /// (`node`, 0) after its start and (`node`, length) before its end.
  ///
  /// https://dom.spec.whatwg.org/#contained
  public func isContained(_ node: NodeID, in range: StaticRange) -> Bool {
    let first = BoundaryPoint(node: node, offset: 0)
    let last = BoundaryPoint(node: node, offset: length(of: node))
    return position(of: first, relativeTo: range.start) == .after
      && position(of: last, relativeTo: range.end) == .before
  }

  private func isText(_ node: NodeID) -> Bool {
    kind(of: node) == .text || kind(of: node) == .cdataSection
  }

  private func clamped(_ range: Range<Int>, to node: NodeID) -> Range<Int> {
    let length = length(of: node)
    let lower = min(max(range.lowerBound, 0), length)
    return lower..<min(max(range.upperBound, lower), length)
  }
}
