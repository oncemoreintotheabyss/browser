import DOM

/// Native functions for an element's names and attributes.
///
/// https://dom.spec.whatwg.org/#interface-element
extension DOMBindings {
  func installElementFunctions() {
    define("tagName") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.tagName))
    }
    define("localName") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.localName))
    }
    define("namespaceURI") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.namespaceURI))
    }
    define("prefix") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.prefix))
    }
    define("getAttribute") { [unowned self] arguments in
      .string(
        arguments.node(0).flatMap { self.host.tree.dom.attribute(arguments.string(1), of: $0) })
    }
    define("hasAttribute") { [unowned self] arguments in
      .boolean(
        arguments.node(0).map { self.host.tree.dom.hasAttribute(arguments.string(1), of: $0) }
          ?? false)
    }
    define("getAttributeNames") { [unowned self] arguments in
      .strings(arguments.node(0).map(self.host.tree.dom.attributeNames) ?? [])
    }
    installAttributeMutations()
  }

  private func installAttributeMutations() {
    define("setAttribute") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.setAttribute(arguments.string(1), arguments.string(2), on: element)
      self.frameAttributeChanged(arguments.string(1), of: element, isRemoval: false)
      self.imageAttributeChanged(arguments.string(1), of: element)
      self.mediaAttributeChanged(arguments.string(1), of: element)
      self.linkAttributeChanged(arguments.string(1), of: element)
      return .nothing
    }
    define("removeAttribute") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .nothing }
      if self.host.tree.dom.removeAttribute(arguments.string(1), from: element) != nil {
        self.frameAttributeChanged(arguments.string(1), of: element, isRemoval: true)
        self.imageAttributeChanged(arguments.string(1), of: element)
        self.linkAttributeChanged(arguments.string(1), of: element)
      }
      return .nothing
    }
    define("toggleAttribute") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .boolean(false) }
      let force: Bool? =
        arguments.values.count > 2 && !arguments.values[2].isUndefined
        ? arguments.boolean(2) : nil
      return .boolean(
        try self.host.tree.dom.toggleAttribute(arguments.string(1), force: force, on: element))
    }
  }
}
