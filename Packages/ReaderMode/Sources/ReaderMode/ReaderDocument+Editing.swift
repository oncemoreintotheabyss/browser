import DOM

/// Changing the document's tree. Each only puts nodes where HTML allows them, so the DOM never
/// refuses.
extension ReaderDocument {
  mutating func makeElement(_ name: String, text: String? = nil) -> NodeID {
    let document = tree.dom.nodeDocument(of: article)
    let element = tree.dom.createElement(localName: name, namespace: .htmlNamespace, in: document)
    if let text { append(tree.dom.createTextNode(text, in: document), to: element) }
    return element
  }

  mutating func append(_ node: NodeID, to parent: NodeID) {
    _ = try? tree.dom.append(node, to: parent)
  }

  mutating func replace(_ node: NodeID, with other: NodeID) {
    guard let parent = tree.dom.parent(of: node) else { return }
    _ = try? tree.dom.insert(other, into: parent, before: node)
    tree.dom.remove(node)
  }

  mutating func set(_ attribute: String, to value: String, on element: NodeID) {
    _ = try? tree.dom.setAttribute(attribute, value, on: element)
  }

  /// The elements in `root` with one of `names`, in tree order.
  func elements(named names: Set<String>, in root: NodeID) -> [NodeID] {
    tree.dom.descendants(of: root).filter { node in
      tree.dom.kind(of: node) == .element
        && tree.dom.localName(of: node).map(names.contains) ?? false
    }
  }
}
