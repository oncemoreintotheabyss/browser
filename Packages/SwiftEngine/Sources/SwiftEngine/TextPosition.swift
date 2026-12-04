import StyleOutput

/// A place in the text of a laid-out page: a styled text node and a UTF-16
/// offset into its text, which is its DOM node's data.
///
/// Ordered as the document is: styled nodes are numbered in tree order, and
/// text nodes have no children.
struct TextPosition: Sendable, Hashable, Comparable {
  let node: StyledNodeID
  let offset: Int

  static func < (left: Self, right: Self) -> Bool {
    (left.node.index, left.offset) < (right.node.index, right.offset)
  }
}
