import DOM

/// Native functions that read what a document and a doctype keep beside the tree: a
/// document's URL, encoding, and content type, and a doctype's public and system IDs.
///
/// https://dom.spec.whatwg.org/#interface-document
/// https://dom.spec.whatwg.org/#interface-documenttype
extension DOMBindings {
  func installDocumentPropertyFunctions() {
    define("nodeURL") { [unowned self] arguments in
      .string(arguments.node(0).map(self.host.tree.dom.url))
    }
    define("encodingName") { [unowned self] arguments in
      .string(arguments.node(0).map(self.host.tree.dom.encodingName))
    }
    define("contentType") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.contentType))
    }
    define("publicID") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.publicID))
    }
    define("systemID") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.systemID))
    }
  }
}
