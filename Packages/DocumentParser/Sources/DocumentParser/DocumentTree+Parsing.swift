import DOM
import HTMLParser

extension DocumentTree {
  /// Parses `html` as a whole document into a new HTML document in ``dom`` and returns the
  /// document.
  ///
  /// `isScriptingEnabled` decides how `<noscript>` is parsed. Scripts are never run. With a
  /// `sanitizer`, the parser's sanitizer configuration, what it does not allow is left out as
  /// the tree is built, as "parse HTML from a string" does for `Document.parseHTML()`.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#parse-html-from-a-string
  @discardableResult
  public mutating func parseDocument(
    _ html: String,
    isScriptingEnabled: Bool = false,
    sanitizer: (any HTMLSanitizerConfiguration)? = nil
  ) -> NodeID {
    let document = dom.createDocument(language: .html)
    let builder = HTMLTreeBuilder(
      html, isScriptingEnabled: isScriptingEnabled, sanitizer: sanitizer)
    run(builder, applier: TreeEventApplier(document: document, root: document))
    return document
  }

  /// Parses `text`, the whole of a text file such as a `text/plain` resource, already decoded,
  /// into a new HTML document in ``dom`` whose body is one `pre` element holding the text, and
  /// returns the document.
  ///
  /// `contentType` is the document's content type: the MIME type of the response, such as
  /// `text/css`. The document is an HTML document either way.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#initialise-the-document-object
  @discardableResult
  public mutating func parsePlainTextDocument(
    _ text: String,
    contentType: String = "text/plain"
  ) -> NodeID {
    let document = dom.createDocument(language: .html, contentType: contentType)
    let builder = HTMLTreeBuilder(plainText: text)
    run(builder, applier: TreeEventApplier(document: document, root: document))
    return document
  }

  /// Parses `html` as a fragment in the context of the element `context` and replaces the
  /// element's children with the result, as setting `innerHTML` does. When `context` is a
  /// `template`, its template contents get the result instead. With a `sanitizer`, the
  /// parser's sanitizer configuration, what it does not allow is left out as the fragment is
  /// built, as `setHTML()` does.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#html-fragment-parsing-algorithm
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-innerhtml
  public mutating func parseFragment(
    _ html: String,
    into context: NodeID,
    isScriptingEnabled: Bool = false,
    sanitizer: (any HTMLSanitizerConfiguration)? = nil
  ) {
    let document = dom.nodeDocument(of: context)
    let fragment = dom.createDocumentFragment(in: document)
    let builder = HTMLTreeBuilder(
      fragment: html,
      context: fragmentContext(for: context),
      isScriptingEnabled: isScriptingEnabled,
      sanitizer: sanitizer
    )
    let applier = TreeEventApplier(document: document, root: fragment)
    run(builder, applier: applier)
    // https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#target-for-html-insertion
    let target = dom.templateContents(of: context) ?? context
    try? dom.replaceChildren(of: target, with: fragment)
    applier.fragmentInserted(into: target, in: &self)
  }

  /// Parses `html` into a new HTML document in `dom`, pausing at each `</script>` for
  /// `scripts` to run it, and returns the document.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing
  public mutating func parseDocument(
    _ html: String,
    isScriptingEnabled: Bool,
    scripts: inout some ScriptElementHandling
  ) -> NodeID {
    let document = dom.createDocument(language: .html)
    let builder = HTMLTreeBuilder(html, isScriptingEnabled: isScriptingEnabled)
    run(builder, applier: TreeEventApplier(document: document, root: document), scripts: &scripts)
    return document
  }

  private mutating func run(_ builder: consuming HTMLTreeBuilder, applier: TreeEventApplier) {
    var scripts = IgnoredScripts()
    run(builder, applier: applier, scripts: &scripts)
  }

  private mutating func run(
    _ builder: consuming HTMLTreeBuilder,
    applier: TreeEventApplier,
    scripts: inout some ScriptElementHandling
  ) {
    var builder = builder
    var applier = applier
    while let event = builder.nextEvent() {
      applier.apply(event, to: &self)
      if case .runScript(let id) = event {
        scripts.runScript(applier.node(id), startLine: applier.startLine(of: id), in: &self)
      }
    }
  }

  /// The context element as the parser needs it: its name, its attributes, whether it is in
  /// a `form`, and its document's mode.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#initialize-an-html-fragment-parser
  func fragmentContext(for context: NodeID) -> HTMLFragmentContext {
    let namespace = NamespaceMapping.elementNamespace(dom.namespaceURI(of: context))
    let isInForm =
      dom.isHTMLElement(context, named: "form")
      || dom.ancestors(of: context).contains { dom.isHTMLElement($0, named: "form") }
    let mode = dom.mode(of: dom.nodeDocument(of: context)) ?? .noQuirks
    return HTMLFragmentContext(
      namespace: namespace ?? .html,
      localName: dom.localName(of: context) ?? "",
      attributes: dom.attributes(of: context).map(NamespaceMapping.treeAttribute),
      hasFormAncestor: isInForm,
      documentMode: NamespaceMapping.documentMode(mode)
    )
  }
}
