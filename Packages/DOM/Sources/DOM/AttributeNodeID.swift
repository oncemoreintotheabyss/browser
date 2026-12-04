/// Names one `Attr` node of a ``DOMTree``: an attribute as an object of its
/// own, which keeps its identity while it moves from element to element and
/// keeps its value when it is removed.
///
/// Elements store attributes as plain ``Attribute`` values. An `Attr` node is
/// made only when one is asked for (``DOMTree/attributeNode(_:of:)``,
/// ``DOMTree/createAttribute(_:in:)``), and asking again for the same
/// attribute of the same element returns the same `AttributeNodeID`. It is not
/// a ``NodeID``: an `Attr` is never in a tree, and every tree read would
/// otherwise have to expect one.
///
/// https://dom.spec.whatwg.org/#interface-attr
public struct AttributeNodeID: Hashable, Sendable {
  /// Where this node's record is in the tree's `attributeNodes`.
  let index: UInt32
}
