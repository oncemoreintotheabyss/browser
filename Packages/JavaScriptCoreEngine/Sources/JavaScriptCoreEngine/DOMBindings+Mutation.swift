import DOM

/// Native functions that create nodes and change the tree's shape.
///
/// https://dom.spec.whatwg.org/#mutation-algorithms
extension DOMBindings {
  func installMutationFunctions() {
    define("insertBefore") { arguments throws(DOMError) in
      guard let parent = arguments.node(0), let node = arguments.node(1) else { return .nothing }
      let inserted = try self.host.tree.dom.insert(node, into: parent, before: arguments.node(2))
      self.updateFrames()
      return .node(inserted)
    }
    define("removeChild") { arguments throws(DOMError) in
      guard let parent = arguments.node(0), let child = arguments.node(1) else { return .nothing }
      let removed = try self.host.tree.dom.removeChild(child, from: parent)
      self.updateFrames()
      return .node(removed)
    }
    define("replaceChild") { arguments throws(DOMError) in
      guard let parent = arguments.node(0), let node = arguments.node(1),
        let child = arguments.node(2)
      else { return .nothing }
      let replaced = try self.host.tree.dom.replaceChild(child, with: node, in: parent)
      self.updateFrames()
      return .node(replaced)
    }
    define("remove") { arguments in
      arguments.node(0).map { self.host.tree.dom.remove($0) }
      self.updateFrames()
      return .nothing
    }
    define("append") { arguments throws(DOMError) in
      guard let parent = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.append(arguments.nodesOrStrings(1), to: parent)
      self.updateFrames()
      return .nothing
    }
    define("prepend") { arguments throws(DOMError) in
      guard let parent = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.prepend(arguments.nodesOrStrings(1), to: parent)
      self.updateFrames()
      return .nothing
    }
    define("cloneNode") { arguments in
      guard let node = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.clone(node, subtree: arguments.boolean(1)))
    }
    installCreationFunctions()
  }

  private func installCreationFunctions() {
    define("createElement") { arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(try self.host.tree.dom.createElement(arguments.string(1), in: document))
    }
    define("createElementNS") { arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(
        try self.host.tree.dom.createElement(
          qualifiedName: arguments.string(2), namespace: arguments.optionalString(1), in: document))
    }
    define("createTextNode") { arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createTextNode(arguments.string(1), in: document))
    }
    define("createComment") { arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createComment(arguments.string(1), in: document))
    }
    define("createDocumentFragment") { arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createDocumentFragment(in: document))
    }
  }
}
