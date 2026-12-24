import DOM

/// Native functions behind `DOMImplementation`: new doctypes and new empty documents.
///
/// https://dom.spec.whatwg.org/#interface-domimplementation
extension DOMBindings {
  func installDOMImplementationFunctions() {
    // `createDocumentType(document, name, publicId, systemId)`.
    define("createDocumentType") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .nothing }
      return .node(
        try self.host.tree.dom.createDocumentType(
          validating: arguments.string(1), publicID: arguments.string(2),
          systemID: arguments.string(3), in: document))
    }
    // `createEmptyDocument(isHTML, contentType)`: a document with no children.
    define("createEmptyDocument") { [unowned self] arguments in
      let language: DocumentLanguage = arguments.boolean(0) ? .html : .xml
      return .node(
        self.host.tree.dom.createDocument(language: language, contentType: arguments.string(1)))
    }
  }
}
