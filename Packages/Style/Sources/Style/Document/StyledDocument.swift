import DOM
import StyleOutput

/// A styled tree built from a `DOMTree`, with the way back from each styled
/// node to the DOM node it came from.
public struct StyledDocument: Sendable {
  /// What Layout consumes.
  public var tree: StyledTree

  /// The DOM node each `StyledNodeOrigin.node` number stands for: the
  /// number is an index into this list.
  public let nodes: [NodeID]

  /// The DOM node a styled node came from: an element, a text node, or, for
  /// a pseudo-element and its text, the originating element.
  public func node(for styledNode: StyledNodeID) -> NodeID {
    nodes[Int(tree.origin(of: styledNode).node)]
  }

  /// The styled node of a DOM element or text node, if it has one.
  public func styledNode(for node: NodeID) -> StyledNodeID? {
    styledNodes[node]
  }

  private let styledNodes: [NodeID: StyledNodeID]

  init(tree: StyledTree, nodes: [NodeID], styledNodes: [NodeID: StyledNodeID]) {
    self.tree = tree
    self.nodes = nodes
    self.styledNodes = styledNodes
  }

  /// The computed style of a DOM element.
  public func style(of element: NodeID) -> ComputedStyle? {
    styledNodes[element].map { tree.style(of: $0) }
  }
}
