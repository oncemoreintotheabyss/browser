import DOM
import DocumentParser

/// The native function behind `XMLHttpRequest`'s document response: a response's decoded text
/// parsed by the HTML parser or the XML parser, with scripting disabled, into a document whose
/// URL is the response's, whose origin is the asking document's, and whose content type is its
/// MIME type's essence.
///
/// https://xhr.spec.whatwg.org/#document-response
extension DOMBindings {
  func installResponseDocumentFunctions() {
    // `parseResponseDocument(text, isHTML, contentType, url)`: the document, or null for XML
    // that is not well-formed.
    define("parseResponseDocument") { [unowned self] arguments in
      let text = arguments.string(0)
      let contentType = arguments.string(2)
      let document: NodeID
      if arguments.boolean(1) {
        document = self.host.tree.parseDocument(text)
      } else {
        let parsed = self.host.tree.parseXMLDocument(text, contentType: contentType)
        guard parsed.error == nil else { return .node(nil) }
        document = parsed.document
      }
      self.host.tree.dom.setURL(arguments.string(3), of: document)
      // Its origin is that of the document whose window asked: the relevant settings object's.
      if let window = self.host.document {
        self.host.tree.dom.inheritOrigin(from: window, into: document)
      }
      // Its scripts are marked so that they never run, as `DOMParser`'s are.
      self.markScriptsStarted(in: document)
      return .node(document)
    }
  }
}
