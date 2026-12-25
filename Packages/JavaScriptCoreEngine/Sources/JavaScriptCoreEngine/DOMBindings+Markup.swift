import DOM
import DocumentParser

/// Native functions for markup: `innerHTML` and `outerHTML`, and `DOMParser`'s HTML and XML
/// documents, through `DocumentParser`.
///
/// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-innerhtml
extension DOMBindings {
  func installMarkupFunctions() {
    define("innerHTML") { [unowned self] arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTMLFragment(of: $0) })
    }
    define("outerHTML") { [unowned self] arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTML(of: $0) })
    }
    define("setInnerHTML") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .nothing }
      self.host.tree.parseFragment(arguments.string(1), into: element)
      // The fragment parser's scripts never run.
      self.markScriptsStarted(in: element)
      self.treeDidChange()
      return .nothing
    }
    define("parseHTMLDocument") { [unowned self] arguments in
      let document = self.host.tree.parseDocument(arguments.string(0))
      // `DOMParser`'s scripts are marked unexecutable.
      self.markScriptsStarted(in: document)
      return .node(document)
    }
    // `parseXMLDocument(string, contentType)`: `DOMParser`'s XML types.
    define("parseXMLDocument") { [unowned self] arguments in
      let parsed = self.host.tree.parseXMLDocument(
        arguments.string(0), contentType: arguments.string(1))
      if parsed.error != nil { self.replaceWithParserError(parsed.document) }
      self.markScriptsStarted(in: parsed.document)
      return .node(parsed.document)
    }
  }

  /// Leaves `document`, whose XML was not well-formed, with only a `parsererror` element, as
  /// `DOMParser` does.
  ///
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-domparser-parsefromstring
  private func replaceWithParserError(_ document: NodeID) {
    for child in host.tree.dom.children(of: document) {
      host.tree.dom.remove(child)
    }
    let root = host.tree.dom.createElement(
      localName: "parsererror", namespace: Self.parserErrorNamespace, in: document)
    _ = try? host.tree.dom.append(root, to: document)
  }

  private static let parserErrorNamespace = "http://www.mozilla.org/newlayout/xml/parsererror.xml"
}
