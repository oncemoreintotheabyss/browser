import DOM

/// Native functions that find elements: by ID, name, and class, and by selectors, which
/// the page's ``SelectorParsing`` parses.
///
/// https://dom.spec.whatwg.org/#scope-match-a-selectors-string
extension DOMBindings {
  func installQueryFunctions() {
    define("getElementById") { [unowned self] arguments in
      .node(
        arguments.node(0).flatMap {
          self.host.tree.dom.element(withID: arguments.string(1), in: $0)
        })
    }
    define("getElementsByTagName") { [unowned self] arguments in
      .nodes(
        arguments.node(0).map {
          self.host.tree.dom.elements(withTagName: arguments.string(1), in: $0)
        } ?? [])
    }
    define("getElementsByClassName") { [unowned self] arguments in
      .nodes(
        arguments.node(0).map {
          self.host.tree.dom.elements(withClassNames: arguments.string(1), in: $0)
        } ?? [])
    }
    define("querySelectorAll") { [unowned self] arguments throws(DOMError) in
      guard let root = arguments.node(0) else { return .nodes([]) }
      return .nodes(try self.scopeMatch(arguments.string(1), in: root, firstOnly: false))
    }
    define("querySelector") { [unowned self] arguments throws(DOMError) in
      guard let root = arguments.node(0) else { return .node(nil) }
      return .node(try self.scopeMatch(arguments.string(1), in: root, firstOnly: true).first)
    }
    // `mutationCount()`: the tree's count of mutations, which a live collection compares to
    // keep its nodes until the tree changes.
    define("mutationCount") { [unowned self] _ in
      .number(Int(truncatingIfNeeded: self.host.tree.dom.mutationCount))
    }
    installMatchingFunctions()
  }

  private func installMatchingFunctions() {
    define("matches") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .boolean(false) }
      let selector = try self.host.selectors.parseSelectorList(arguments.string(1))
      return .boolean(self.host.tree.dom.matches(element, selector: selector))
    }
    define("closest") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .node(nil) }
      let selector = try self.host.selectors.parseSelectorList(arguments.string(1))
      return .node(self.host.tree.dom.closest(element, matching: selector))
    }
    define("namedElementIDs") { [unowned self] _ in .strings(self.namedElementIDs()) }
  }

  /// The descendants of `root` that match `selectors`, in tree order, with `root` as the
  /// scoping root.
  private func scopeMatch(
    _ selectors: String, in root: NodeID, firstOnly: Bool
  ) throws(DOMError) -> [NodeID] {
    let selector = try host.selectors.parseSelectorList(selectors)
    let dom = host.tree.dom
    var found: [NodeID] = []
    var next = dom.following(root, within: root)
    while let node = next {
      if dom.kind(of: node) == .element, selector.matches(node, scopingRoot: root, in: dom) {
        found.append(node)
        if firstOnly { break }
      }
      next = dom.following(node, within: root)
    }
    return found
  }

  /// The IDs of the document's elements, which the window exposes as named properties.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#named-access-on-the-window-object
  private func namedElementIDs() -> [String] {
    guard let document = host.document else { return [] }
    let dom = host.tree.dom
    return dom.descendants(of: document).compactMap { node in
      guard let id = dom.id(of: node), !id.isEmpty else { return nil }
      return id
    }
  }
}
