import CSSParser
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

  /// Each element's computed custom properties, for the elements that
  /// have any.
  private let customProperties: [NodeID: [String: [CSSComponentValue]]]

  /// Each element's computed `color-scheme` and `content`, for the elements
  /// where either is not `normal`.
  private let ownProperties: [NodeID: OwnPropertyValues]

  init(
    tree: StyledTree,
    nodes: [NodeID],
    styledNodes: [NodeID: StyledNodeID],
    customProperties: [NodeID: [String: [CSSComponentValue]]] = [:],
    ownProperties: [NodeID: OwnPropertyValues] = [:],
    colorScheme: ColorScheme = .light
  ) {
    self.tree = tree
    self.nodes = nodes
    self.styledNodes = styledNodes
    self.customProperties = customProperties
    self.ownProperties = ownProperties
    self.colorScheme = colorScheme
  }

  /// The computed value of a DOM element's `color-scheme`, `content`, `page`,
  /// speech longhand (CSS Speech 1), or scroll-driven animation longhand
  /// (Scroll-driven Animations 1), the properties `ComputedStyle` does not
  /// carry, serialized; nil for any other name, or an element that is not styled.
  public func ownPropertyValue(_ name: String, of element: NodeID) -> String? {
    guard styledNodes[element] != nil else { return nil }
    let values = ownProperties[element] ?? OwnPropertyValues()
    switch name {
    case "color-scheme": return OwnPropertySerialization.colorScheme(values.colorScheme)
    case "content": return OwnPropertySerialization.content(values.content)
    case "page": return OwnPropertySerialization.page(values.page)
    default: return values.speech.value(of: name) ?? values.timelines.value(of: name)
    }
  }

  /// Whether `ownPropertyValue(_:of:)` gives a value for the property `name`.
  public static func isOwnProperty(_ name: String) -> Bool {
    ["color-scheme", "content", "page"].contains(name) || SpeechValues.longhands[name] != nil
      || TimelineValues.longhands[name] != nil
  }

  /// The computed value of a DOM element's custom property `name`
  /// (`--` included), serialized: its tokens with `var()` substituted,
  /// without white space at either end (CSS Custom Properties 1, section
  /// 2), and one space when that leaves nothing. Nil when the element has no such property,
  /// or it is the guaranteed-invalid value.
  public func customPropertyValue(_ name: String, of element: NodeID) -> String? {
    guard let values = customProperties[element]?[name] else { return nil }
    var trimmed = values[...]
    while trimmed.first?.isWhitespace == true { trimmed.removeFirst() }
    while trimmed.last?.isWhitespace == true { trimmed.removeLast() }
    // An empty value is written as one space, so that it reads apart from an absent one.
    guard !trimmed.isEmpty else { return " " }
    return CSSSerialization.componentValues(Array(trimmed))
  }

  /// The computed style of a DOM element.
  public func style(of element: NodeID) -> ComputedStyle? {
    styledNodes[element].map { tree.style(of: $0) }
  }
}
