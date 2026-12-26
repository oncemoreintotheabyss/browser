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
    // `setHTML(element, html, parserSanitizer, runScripts)`: "set and filter HTML", the
    // children of the element (or its template contents) replaced by the fragment parsed with
    // the parser sanitizer configuration, null for none. The fragment's scripts run once
    // connected only when `runScripts` is true.
    // https://html.spec.whatwg.org/#set-and-filter-html
    define("setHTML") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .nothing }
      let runScripts = arguments.boolean(3)
      // From here on mutations look for scripts to prepare, the document's own taken as the
      // parser's.
      if runScripts { self.noteScriptElement() }
      self.host.tree.parseFragment(
        arguments.string(1), into: element, sanitizer: arguments.parserSanitizer(2))
      if !runScripts { self.markScriptsStarted(in: element) }
      self.treeDidChange()
      return .nothing
    }
    // `parseHTMLDocument(html, parserSanitizer)`: `DOMParser`'s HTML, and `parseHTML()`'s and
    // `parseHTMLUnsafe()`'s, with the parser sanitizer configuration, when given.
    define("parseHTMLDocument") { [unowned self] arguments in
      let document = self.host.tree.parseDocument(
        arguments.string(0), sanitizer: arguments.parserSanitizer(1))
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
