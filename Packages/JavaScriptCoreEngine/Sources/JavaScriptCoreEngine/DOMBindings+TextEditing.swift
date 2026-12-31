import DOM

/// Native functions that edit character data by offset and insert next to an element, through
/// the DOM's own algorithms: `CharacterData`'s `substringData()`, `insertData()`,
/// `deleteData()`, and `replaceData()`, `Text.splitText()`, and `Element`'s
/// `insertAdjacentElement()` and `insertAdjacentText()`. Offsets and counts are in UTF-16
/// code units.
///
/// https://dom.spec.whatwg.org/#interface-characterdata
/// https://dom.spec.whatwg.org/#dom-element-insertadjacentelement
extension DOMBindings {
  func installTextEditingFunctions() {
    define("substringData") { [unowned self] arguments throws(DOMError) in
      guard let node = arguments.node(0) else { return .string(nil) }
      return .string(
        try self.host.tree.dom.substringData(
          of: node, offset: arguments.integer(1), count: arguments.integer(2)))
    }
    define("replaceData") { [unowned self] arguments throws(DOMError) in
      guard let node = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.replaceData(
        of: node, offset: arguments.integer(1), count: arguments.integer(2),
        with: arguments.string(3))
      self.updateInlineStyles()
      return .nothing
    }
    define("splitText") { [unowned self] arguments throws(DOMError) in
      guard let node = arguments.node(0) else { return .nothing }
      let rest = try self.host.tree.dom.splitText(node, at: arguments.integer(1))
      self.treeDidChange()
      return .node(rest)
    }
    define("insertAdjacentElement") { [unowned self] arguments throws(DOMError) in
      guard let target = arguments.node(0), let element = arguments.node(2) else {
        return .nothing
      }
      let inserted = try self.host.tree.dom.insertAdjacentElement(
        element, position: arguments.string(1), relativeTo: target)
      self.treeDidChange()
      return .node(inserted)
    }
    define("insertAdjacentText") { [unowned self] arguments throws(DOMError) in
      guard let target = arguments.node(0) else { return .nothing }
      try self.host.tree.dom.insertAdjacentText(
        arguments.string(2), position: arguments.string(1), relativeTo: target)
      self.treeDidChange()
      return .nothing
    }
  }
}
