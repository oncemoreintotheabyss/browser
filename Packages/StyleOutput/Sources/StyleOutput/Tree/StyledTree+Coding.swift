// In JSON a styled tree is nested the way the document is, which is what a
// person writing a fixture wants to see:
//
//     { "root": {
//         "node": 1,
//         "style": { "display": "block" },
//         "children": [
//           { "node": 2, "text": "Hello" }
//         ]
//     } }
//
// A node with `text` is a run of text and has nothing else but `node` and
// `pseudoElement`. Any other node is an element: `style` is its computed
// style (required; `{}` is the initial style), `children` may be left
// out when it has none, `element` is the local name of an HTML element
// (`"fieldset"`), `replaced` is its `ReplacedContent` when it is a
// replaced element, and `span` is its `TableSpan` when it is a table cell or
// column that spans more than one. Reading adds nodes in document order, so node
// identifiers count up from 0 in the order the nodes appear in the file.

extension StyledTree: Codable {
  private enum CodingKeys: String, CodingKey {
    case images
    case root
  }

  /// One loaded image as the JSON lists it.
  private struct LoadedImage: Codable {
    var reference: ImageReference
    var content: ReplacedContent
  }

  /// Reads the nested form described at the top of this file, and the
  /// loaded images, a list of `{ "reference": …, "content": … }`.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    for loaded in try container.decodeIfPresent([LoadedImage].self, forKey: .images) ?? [] {
      setImage(loaded.content, for: loaded.reference)
    }
    guard let root = try container.decodeIfPresent(NestedNode.self, forKey: .root) else { return }
    guard let style = root.style else { throw NestedNode.invalid("the root must be an element") }
    let identifier = setRoot(style: style, origin: root.origin, elementName: root.element)
    if let replaced = root.replaced { setReplacedContent(replaced, of: identifier) }
    setTableSpan(root.span, of: identifier)
    try append(root.children ?? [], to: identifier)
  }

  /// Writes the nested form described at the top of this file.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    let loaded = images.map { LoadedImage(reference: $0.key, content: $0.value) }
      .sorted {
        ($0.reference.url, $0.reference.baseURL ?? "") < (
          $1.reference.url, $1.reference.baseURL ?? ""
        )
      }
    if !loaded.isEmpty {
      try container.encode(loaded, forKey: .images)
    }
    try container.encodeIfPresent(root.map(nested), forKey: .root)
  }

  private mutating func append(_ children: [NestedNode], to parent: StyledNodeID) throws {
    for child in children {
      if let text = child.text {
        appendText(text, origin: child.origin, to: parent)
      } else if let style = child.style {
        let identifier = appendElement(
          style: style, origin: child.origin, elementName: child.element, to: parent)
        if let replaced = child.replaced { setReplacedContent(replaced, of: identifier) }
        setTableSpan(child.span, of: identifier)
        try append(child.children ?? [], to: identifier)
      }
    }
  }

  private func nested(_ node: StyledNodeID) -> NestedNode {
    let origin = origin(of: node)
    var nested = NestedNode(node: origin.node, pseudoElement: origin.pseudoElement)
    switch nodes[node.index].content {
    case .element(let style):
      nested.style = style
      nested.element = elementName(of: node)
      nested.replaced = replacedContent(of: node)
      nested.span = nodes[node.index].tableSpan
      let children = children(of: node)
      nested.children = children.isEmpty ? nil : children.map(self.nested)
    case .text(let text):
      nested.text = text
    }
    return nested
  }
}

/// A node as the JSON has it: an element with its children inside it, or a
/// run of text.
private struct NestedNode: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case children
    case element
    case node
    case pseudoElement
    case replaced
    case span
    case style
    case text
  }

  var node: UInt64
  var pseudoElement: PseudoElement?
  var text: String?
  var style: ComputedStyle?
  var element: String?
  var replaced: ReplacedContent?
  var span: TableSpan?
  var children: [NestedNode]?

  var origin: StyledNodeOrigin { StyledNodeOrigin(node: node, pseudoElement: pseudoElement) }

  init(node: UInt64, pseudoElement: PseudoElement?) {
    self.node = node
    self.pseudoElement = pseudoElement
  }

  init(from decoder: any Decoder) throws {
    try UnknownKeys.reject(in: decoder) { CodingKeys(rawValue: $0) != nil }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    node = try container.decode(UInt64.self, forKey: .node)
    pseudoElement = try container.decodeIfPresent(PseudoElement.self, forKey: .pseudoElement)
    text = try container.decodeIfPresent(String.self, forKey: .text)
    style = try container.decodeIfPresent(ComputedStyle.self, forKey: .style)
    element = try container.decodeIfPresent(String.self, forKey: .element)
    replaced = try container.decodeIfPresent(ReplacedContent.self, forKey: .replaced)
    span = try container.decodeIfPresent(TableSpan.self, forKey: .span)
    children = try container.decodeIfPresent([NestedNode].self, forKey: .children)
    if text == nil, style == nil { throw Self.invalid("an element needs a style") }
    let hasElementParts =
      style != nil || children != nil || element != nil || replaced != nil || span != nil
    if text != nil, hasElementParts {
      throw Self.invalid(
        "a run of text has no style, children, element name, replaced content, or span")
    }
  }

  static func invalid(_ description: String) -> DecodingError {
    DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: description))
  }
}
