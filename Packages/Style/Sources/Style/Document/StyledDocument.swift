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

  /// The root element's used color scheme, which is the canvas's (CSS
  /// Color Adjust 1, section 2.1: "the used color scheme of the root
  /// element" decides "the color of the canvas surface").
  public let colorScheme: ColorScheme

  /// The color of the canvas where no element gives it a background: the
  /// `Canvas` system color in the root's used color scheme. Paint takes it
  /// as `DocumentPainter`'s `canvasColor`.
  public var canvasColor: AbsoluteColor {
    SystemColors.color(named: "canvas", in: colorScheme) ?? AbsoluteColor(rgb: 0xffffff)
  }

  init(
    tree: StyledTree,
    nodes: [NodeID],
    styledNodes: [NodeID: StyledNodeID],
    colorScheme: ColorScheme = .light
  ) {
    self.tree = tree
    self.nodes = nodes
    self.styledNodes = styledNodes
    self.colorScheme = colorScheme
  }

  /// The computed style of a DOM element.
  public func style(of element: NodeID) -> ComputedStyle? {
    styledNodes[element].map { tree.style(of: $0) }
  }
}
