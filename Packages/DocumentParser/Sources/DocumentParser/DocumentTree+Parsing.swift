import DOM
import HTMLParser

extension DocumentTree {
  /// Parses `html` as a whole document into a new HTML document in ``dom`` and returns the
  /// document.
  ///
  /// `isScriptingEnabled` decides how `<noscript>` is parsed. Scripts are never run.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing
  @discardableResult
  public mutating func parseDocument(_ html: String, isScriptingEnabled: Bool = false) -> NodeID {
    let document = dom.createDocument(language: .html)
    let builder = HTMLTreeBuilder(html, isScriptingEnabled: isScriptingEnabled)
    run(builder, applier: TreeEventApplier(document: document, root: document))
    return document
  }

  /// Parses `html` as a fragment in the context of the element `context` and replaces the
  /// element's children with the result, as setting `innerHTML` does. When `context` is a
  /// `template`, its template contents get the result instead.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#html-fragment-parsing-algorithm
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-innerhtml
  public mutating func parseFragment(
    _ html: String,
    into context: NodeID,
    isScriptingEnabled: Bool = false
  ) {
    let document = dom.nodeDocument(of: context)
    let fragment = dom.createDocumentFragment(in: document)
    let builder = HTMLTreeBuilder(
      fragment: html,
      context: fragmentContext(for: context),
      isScriptingEnabled: isScriptingEnabled
    )
    let applier = TreeEventApplier(document: document, root: fragment)
    run(builder, applier: applier)
    let target = templateTarget(of: context) ?? context
    try? dom.replaceChildren(of: target, with: fragment)
    applier.fragmentInserted(into: target, in: &self)
  }

  /// The template contents of `context` when it is an HTML `template`. A template the parser
  /// did not make (one created through the DOM directly) gets its contents now: the DOM does
  /// not run the HTML standard's creation steps, which would have made them already.
  ///
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#target-for-html-insertion
  private mutating func templateTarget(of context: NodeID) -> NodeID? {
    guard dom.isHTMLElement(context, named: "template") else { return nil }
    if let contents = templateContents(of: context) { return contents }
    let contents = dom.createDocumentFragment(in: dom.nodeDocument(of: context))
    templateContentsByTemplate[context] = contents
    return contents
  }

  private mutating func run(_ builder: consuming HTMLTreeBuilder, applier: TreeEventApplier) {
    var builder = builder
    var applier = applier
    while let event = builder.nextEvent() {
      applier.apply(event, to: &self)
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
