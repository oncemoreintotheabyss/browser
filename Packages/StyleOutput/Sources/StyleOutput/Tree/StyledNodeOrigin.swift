/// Where a styled node came from: a node of the document, or a
/// pseudo-element of one.
///
/// This package does not depend on the DOM. `node` is a number whoever built
/// the tree chose and can map back to its own node (for a `DOMTree`, the
/// `NodeID`); nothing downstream interprets it.
///
/// - An element or a text node of the document: `node` is that node and
///   `pseudoElement` is nil.
/// - A `::before`, `::after`, or `::marker` box: `node` is the element it
///   belongs to (its originating element) and `pseudoElement` says which.
/// - The text of a pseudo-element (its `content` string, or a list marker's
///   bullet or number): the same `node` and `pseudoElement` as the
///   pseudo-element it is in.
public struct StyledNodeOrigin: Sendable, Hashable, Codable {
  /// The document node, as a number the tree's builder chose.
  public var node: UInt64

  /// Which pseudo-element of `node` this is, or nil for the node itself.
  public var pseudoElement: PseudoElement?

  /// Creates an origin.
  public init(node: UInt64, pseudoElement: PseudoElement? = nil) {
    self.node = node
    self.pseudoElement = pseudoElement
  }
}

/// The pseudo-elements that generate boxes. Each raw value is the CSS name
/// without its colons, which is also the JSON form.
///
/// [CSS Pseudo-Elements 4, section 4](https://drafts.csswg.org/css-pseudo-4/#treelike)
public enum PseudoElement: String, Sendable, Hashable, Codable, CaseIterable {
  case after
  case before
  case marker
}
