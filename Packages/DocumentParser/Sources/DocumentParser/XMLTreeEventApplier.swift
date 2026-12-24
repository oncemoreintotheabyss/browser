import DOM
import XMLSyntax

/// Applies the tree-construction events of one XML parse to a ``DocumentTree``, as
/// ``TreeEventApplier`` does for HTML.
///
/// It keeps the map from XMLSyntax's ``XMLNodeID`` to the DOM's `NodeID`. XML has none of the
/// HTML parser's insertion side work (form owners, `selectedcontent`), so it only builds.
struct XMLTreeEventApplier {
  /// The document every node goes into.
  let document: NodeID

  /// The DOM node for each parser identifier, indexed by its raw value: the parser hands out
  /// identifiers densely and in increasing order.
  private var nodes: [NodeID]

  /// The start tag line of each element, by parser identifier, for scripts' error messages.
  private var startLines: [Int] = [0]

  init(document: NodeID) {
    self.document = document
    nodes = [document]
  }

  /// The DOM node for a parser identifier. The parser only names nodes it created.
  func node(_ id: XMLNodeID) -> NodeID {
    guard id.rawValue < nodes.count else {
      preconditionFailure("XMLTreeBuilder named a node it never created: \(id.rawValue)")
    }
    return nodes[id.rawValue]
  }

  /// The line of an element's start tag.
  func startLine(of id: XMLNodeID) -> Int? {
    id.rawValue < startLines.count ? startLines[id.rawValue] : nil
  }

  mutating func apply(_ event: XMLTreeEvent, to tree: inout DocumentTree) {
    switch event {
    case .closeElement, .finish, .runScript: break
    case .createElement(let id, let description): createElement(id, description, in: &tree)
    case .insert(let id, let parent): append(node(id), to: parent, in: &tree)
    case .insertCDATASection(let data, let parent):
      // The DOM refuses only in an HTML document or for data holding `]]>`, which a CDATA
      // section never does.
      guard let section = try? tree.dom.createCDATASection(data, in: document) else { break }
      append(section, to: parent, in: &tree)
    case .insertComment(let data, let parent):
      let comment = tree.dom.createComment(data, in: document)
      append(comment, to: parent, in: &tree)
    case .insertDocumentType(let name, let publicIdentifier, let systemIdentifier):
      let doctype = tree.dom.createDocumentType(
        name: name, publicID: publicIdentifier, systemID: systemIdentifier, in: document)
      append(doctype, to: .document, in: &tree)
    case .insertProcessingInstruction(let target, let data, let parent):
      let instruction = tree.dom.createProcessingInstruction(
        uncheckedTarget: target, data: data, in: document)
      append(instruction, to: parent, in: &tree)
    case .insertText(let text, let parent):
      // XMLTreeBuilder already merged the text read for one node.
      let textNode = tree.dom.createTextNode(text, in: document)
      append(textNode, to: parent, in: &tree)
    }
  }

  private mutating func createElement(
    _ id: XMLNodeID,
    _ description: XMLElementDescription,
    in tree: inout DocumentTree
  ) {
    let element = tree.dom.createElement(
      localName: description.localName, namespace: description.namespace,
      prefix: description.prefix, in: document)
    for attribute in description.attributes {
      let domAttribute = Attribute(
        localName: attribute.localName, value: attribute.value, namespace: attribute.namespace,
        prefix: attribute.prefix)
      tree.dom.setAttribute(domAttribute, on: element)
    }
    nodes.append(element)
    startLines.append(description.position.line)
    precondition(nodes.count == id.rawValue + 1, "XMLTreeBuilder skipped an identifier")
  }

  private func append(_ child: NodeID, to parent: XMLNodeID, in tree: inout DocumentTree) {
    TreeEventApplier.insert(child, into: node(parent), before: nil, in: &tree.dom)
  }

}
