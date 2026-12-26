extension HTMLTreeBuilder {
  /// Creates a builder that parses `text` as the children of `context`: the HTML fragment
  /// parsing algorithm, as `innerHTML` uses it
  /// (https://html.spec.whatwg.org/multipage/parsing.html#html-fragment-parsing-algorithm).
  ///
  /// The events build the fragment's nodes under ``HTMLNodeID/document``, which here stands
  /// for the consumer's fragment root, not for a document. There is no event for the context
  /// element or for the `html` element the algorithm parses inside.
  public init(
    fragment text: String,
    context: HTMLFragmentContext,
    isScriptingEnabled: Bool = false,
    sanitizer: (any HTMLSanitizerConfiguration)? = nil
  ) {
    self.init(text, isScriptingEnabled: isScriptingEnabled, sanitizer: sanitizer)
    let contextElement = OpenElement(
      id: Self.outsideFragment,
      namespace: context.namespace,
      localName: context.localName,
      attributes: context.attributes
    )
    // https://html.spec.whatwg.org/multipage/parsing.html#initialize-an-html-fragment-parser
    // The step numbers are the specification's.
    // 3, 4.
    documentMode = context.documentMode
    // 6.
    fragmentContext = contextElement
    // 11.
    if let state = initialTokenizerState(for: contextElement) {
      tokenizer.switchState(to: state)
    }
    // 12 to 15. Insertions into the root `html` element are redirected to the fragment, so
    // the root is given the fragment's identifier and is never created.
    let root = OpenElement(id: .document, namespace: .html, localName: "html", attributes: [])
    openElements.append(root)
    // 16.
    if contextElement.isHTML("template") {
      templateModes.append(.inTemplate)
    }
    // 18.
    resetInsertionModeAppropriately()
    // 19. Only whether there is such a form matters: it is never on the stack of open
    // elements, and fragment parsing never associates an element with it.
    if context.hasFormAncestor {
      formElementID = Self.outsideFragment
    }
  }

  /// Stands for an element outside the fragment being parsed: the context element, or its
  /// nearest `form` ancestor. It never appears in an event.
  static let outsideFragment = HTMLNodeID(rawValue: -1)

  var isParsingFragment: Bool { fragmentContext != nil }

  private func initialTokenizerState(for context: OpenElement) -> HTMLTokenizerState? {
    guard context.namespace == .html else { return nil }
    switch context.localName {
    case "iframe", "noembed", "noframes", "style", "xmp": return .rawtext
    case "noscript": return isScriptingEnabled ? .rawtext : nil
    case "plaintext": return .plaintext
    case "script": return .scriptData
    case "textarea", "title": return .rcdata
    default: return nil
    }
  }
}
