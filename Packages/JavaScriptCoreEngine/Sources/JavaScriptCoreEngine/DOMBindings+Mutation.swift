import DOM

/// Native functions that create nodes and change the tree's shape.
///
/// https://dom.spec.whatwg.org/#mutation-algorithms
extension DOMBindings {
  func installMutationFunctions() {
    define("insertBefore") { [unowned self] arguments throws(DOMError) in
      guard let parent = arguments.node(0), let node = arguments.node(1) else { return .nothing }
      let inserted = try self.host.tree.dom.insert(node, into: parent, before: arguments.node(2))
      self.treeDidChange()
      return .node(inserted)
    }
    define("removeChild") { [unowned self] arguments throws(DOMError) in
      guard let parent = arguments.node(0), let child = arguments.node(1) else { return .nothing }
      let removed = try self.host.tree.dom.removeChild(child, from: parent)
      self.treeDidChange()
      return .node(removed)
    }
    define("replaceChild") { [unowned self] arguments throws(DOMError) in
      guard let parent = arguments.node(0), let node = arguments.node(1),
        let child = arguments.node(2)
      else { return .nothing }
      let replaced = try self.host.tree.dom.replaceChild(child, with: node, in: parent)
      self.treeDidChange()
      return .node(replaced)
    }
    define("remove") { [unowned self] arguments in
      arguments.node(0).map { self.host.tree.dom.remove($0) }
      self.treeDidChange()
      return .nothing
    }
    define("append") { [unowned self] arguments throws(DOMError) in
      guard let parent = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.append(arguments.nodesOrStrings(1), to: parent)
      self.treeDidChange()
      return .nothing
    }
    define("prepend") { [unowned self] arguments throws(DOMError) in
      guard let parent = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.prepend(arguments.nodesOrStrings(1), to: parent)
      self.treeDidChange()
      return .nothing
    }
    define("cloneNode") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .nothing }
      let copy = self.host.tree.dom.clone(node, subtree: arguments.boolean(1))
      // A clone keeps its original's "already started"; a script's clone is one of a script
      // that started far more often than not, so every one is taken as started.
      self.markScriptsStarted(in: copy)
      self.copyStyleAttributeChecks(from: node, to: copy)
      return .node(copy)
    }
    installCreationFunctions()
  }

  private func installCreationFunctions() {
    define("createElement") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(try self.host.tree.dom.createElement(arguments.string(1), in: document))
    }
    define("createElementNS") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(
        try self.host.tree.dom.createElement(
          qualifiedName: arguments.string(2), namespace: arguments.optionalString(1), in: document))
    }
    define("createTextNode") { [unowned self] arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createTextNode(arguments.string(1), in: document))
    }
    define("createComment") { [unowned self] arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createComment(arguments.string(1), in: document))
    }
    define("createDocumentFragment") { [unowned self] arguments in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(self.host.tree.dom.createDocumentFragment(in: document))
    }
  }

  /// What follows every mutation that can connect or remove an element: the nonces of the
  /// elements it connected are hidden, the inline styles it connected or changed are checked,
  /// the iframes' windows are brought up to date, the script elements it connected go to the
  /// page, and the links it connected fetch their stylesheets.
  func treeDidChange() {
    hideConnectedNonces()
    updateInlineStyles()
    updateFrames()
    updateScripts()
    updateStyleSheetLinks()
  }
}
