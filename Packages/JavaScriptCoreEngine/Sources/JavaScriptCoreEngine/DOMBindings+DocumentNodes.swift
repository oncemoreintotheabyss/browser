import DOM

/// Native functions behind `Document`'s `importNode()`, `adoptNode()`,
/// `createProcessingInstruction()`, and `createCDATASection()`, and the namespaced
/// `getElementsByTagNameNS()`, all of which the DOM implements.
///
/// https://dom.spec.whatwg.org/#interface-document
extension DOMBindings {
  func installDocumentNodeFunctions() {
    // `importNode(document, node, subtree)`: a copy of `node` in `document`.
    define("importNode") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0), let node = arguments.node(1) else { return .nothing }
      let copy = try self.host.tree.dom.importNode(
        node, into: document, subtree: arguments.boolean(2))
      // As with `cloneNode()`, every copied script is taken as started.
      self.markScriptsStarted(in: copy)
      return .node(copy)
    }
    // `adoptNode(document, node)`: `node`, removed from its parent and moved into `document`.
    define("adoptNode") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0), let node = arguments.node(1) else { return .nothing }
      let adopted = try self.host.tree.dom.adopt(node, into: document)
      self.treeDidChange()
      return .node(adopted)
    }
    define("createProcessingInstruction") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(
        try self.host.tree.dom.createProcessingInstruction(
          target: arguments.string(1), data: arguments.string(2), in: document))
    }
    define("createCDATASection") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(try self.host.tree.dom.createCDATASection(arguments.string(1), in: document))
    }
    // `getElementsByTagNameNS(root, namespace, localName)`, namespace null for none.
    define("getElementsByTagNameNS") { [unowned self] arguments in
      .nodes(
        arguments.node(0).map {
          self.host.tree.dom.elements(
            withLocalName: arguments.string(2), namespace: arguments.optionalString(1), in: $0)
        } ?? [])
    }
  }
}
