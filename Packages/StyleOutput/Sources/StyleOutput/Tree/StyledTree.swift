/// The document as Layout sees it: every element with its computed style and
/// every run of text, in document order.
///
/// Style builds one of these from the DOM and the cascade. What it leaves
/// out: comments, doctypes, and anything else that can never make a box.
/// What it keeps: elements with `display: none` (Layout skips them), and
/// white space text exactly as the document has it (Layout collapses it).
/// What it adds: `::before`, `::after`, and `::marker` pseudo-elements, as
/// element nodes in the place CSS puts them (a marker first, then `::before`,
/// then the element's own children, then `::after`) with their generated
/// text as text nodes inside.
///
/// The tree is a value. Nodes are named by ``StyledNodeID`` and everything
/// is read through the tree: `tree.style(of: node)`.
public struct StyledTree: Sendable, Hashable {
  var nodes: [StyledNode] = []

  /// The images styles name by URL (backgrounds), as whoever built the tree
  /// loaded them.
  var images: [ImageReference: ReplacedContent] = [:]

  /// Whether ``zoomed()`` made the tree, so that its styles' lengths are
  /// multiplied by their `zoom` already. The JSON does not say.
  var hasAppliedZoom = false

  /// The root element, or nil while the tree is empty.
  public var root: StyledNodeID? { nodes.isEmpty ? nil : StyledNodeID(index: 0) }

  /// How many nodes the tree has.
  public var count: Int { nodes.count }

  /// Creates an empty tree.
  public init() {}

  // MARK: - Building

  /// Adds the root element. A tree has one root, added before anything else.
  /// `elementName` is as ``elementName(of:)`` describes.
  @discardableResult
  public mutating func setRoot(
    style: ComputedStyle,
    origin: StyledNodeOrigin,
    elementName: String? = nil
  ) -> StyledNodeID {
    precondition(nodes.isEmpty, "a styled tree has one root, added first")
    return add(.element(style), origin: origin, elementName: elementName, parent: nil)
  }

  /// Adds an element or pseudo-element as the last child of `parent`.
  /// `elementName` is as ``elementName(of:)`` describes.
  @discardableResult
  public mutating func appendElement(
    style: ComputedStyle,
    origin: StyledNodeOrigin,
    elementName: String? = nil,
    to parent: StyledNodeID
  ) -> StyledNodeID {
    add(.element(style), origin: origin, elementName: elementName, parent: parent)
  }

  /// Adds a run of text as the last child of `parent`.
  @discardableResult
  public mutating func appendText(
    _ text: String,
    origin: StyledNodeOrigin,
    to parent: StyledNodeID
  ) -> StyledNodeID {
    add(.text(text), origin: origin, elementName: nil, parent: parent)
  }

  /// Makes an element a replaced element showing `content`, or, with nil,
  /// an ordinary element again. A replaced element's children are not
  /// laid out.
  public mutating func setReplacedContent(_ content: ReplacedContent?, of element: StyledNodeID) {
    precondition(kind(of: element) == .element, "only an element is replaced")
    nodes[element.index].replacedContent = content
  }

  /// Says how many columns and rows an element takes as a table cell, or how
  /// many columns it describes as a column. Nil, or nothing said, is one of each.
  public mutating func setTableSpan(_ span: TableSpan?, of element: StyledNodeID) {
    precondition(kind(of: element) == .element, "only an element spans columns and rows")
    nodes[element.index].tableSpan = span == .single ? nil : span
  }

  /// Records what the image a style names as `reference` turned out to be
  /// once loaded: its number for the display list and its natural size.
  /// An image not recorded draws nothing.
  public mutating func setImage(_ content: ReplacedContent, for reference: ImageReference) {
    images[reference] = content
  }

  /// The loaded image a style names as `reference`, or nil when it was not
  /// loaded.
  public func image(for reference: ImageReference) -> ReplacedContent? {
    images[reference]
  }

  private mutating func add(
    _ content: StyledNode.Content,
    origin: StyledNodeOrigin,
    elementName: String?,
    parent: StyledNodeID?
  ) -> StyledNodeID {
    let node = StyledNodeID(index: nodes.count)
    nodes.append(
      StyledNode(content: content, origin: origin, elementName: elementName, parent: parent))
    guard let parent else { return node }
    precondition(kind(of: parent) == .element, "only an element has children")
    if let last = nodes[parent.index].lastChild {
      nodes[last.index].nextSibling = node
    } else {
      nodes[parent.index].firstChild = node
    }
    nodes[parent.index].lastChild = node
    return node
  }

  // MARK: - Reading

  /// Whether the node is an element or a run of text.
  public func kind(of node: StyledNodeID) -> StyledNodeKind {
    switch nodes[node.index].content {
    case .element: .element
    case .text: .text
    }
  }

  /// The computed style of an element. For a run of text, the style of the
  /// element it is in, which is the style text is drawn with.
  public func style(of node: StyledNodeID) -> ComputedStyle {
    var current = node
    while true {
      if case .element(let style) = nodes[current.index].content { return style }
      guard let parent = nodes[current.index].parent else { return .initial }
      current = parent
    }
  }

  /// The text of a run of text, or nil for an element.
  public func text(of node: StyledNodeID) -> String? {
    guard case .text(let text) = nodes[node.index].content else { return nil }
    return text
  }

  /// The local name of an HTML element (`"fieldset"`, `"div"`), for the
  /// rendering rules HTML gives particular elements. Nil for an element in
  /// another namespace, a pseudo-element, text, and an element whose
  /// builder did not say.
  public func elementName(of node: StyledNodeID) -> String? {
    nodes[node.index].elementName
  }

  /// What a replaced element shows, or nil for an element that is not
  /// replaced and for text.
  public func replacedContent(of node: StyledNodeID) -> ReplacedContent? {
    nodes[node.index].replacedContent
  }

  /// How many columns and rows the node takes as a table cell, or how many
  /// columns it describes as a column: one of each unless an attribute says
  /// otherwise. It means nothing for a node whose `display` is neither.
  public func tableSpan(of node: StyledNodeID) -> TableSpan {
    nodes[node.index].tableSpan ?? .single
  }

  /// Where the node came from.
  public func origin(of node: StyledNodeID) -> StyledNodeOrigin {
    nodes[node.index].origin
  }

  /// The node's parent, or nil for the root.
  public func parent(of node: StyledNodeID) -> StyledNodeID? {
    nodes[node.index].parent
  }

  /// The node's first child, or nil when it has none.
  public func firstChild(of node: StyledNodeID) -> StyledNodeID? {
    nodes[node.index].firstChild
  }

  /// The node after this one under the same parent, or nil for a last child.
  public func nextSibling(of node: StyledNodeID) -> StyledNodeID? {
    nodes[node.index].nextSibling
  }

  /// The node's children, in document order.
  public func children(of node: StyledNodeID) -> [StyledNodeID] {
    var children: [StyledNodeID] = []
    var next = nodes[node.index].firstChild
    while let child = next {
      children.append(child)
      next = nodes[child.index].nextSibling
    }
    return children
  }
}
