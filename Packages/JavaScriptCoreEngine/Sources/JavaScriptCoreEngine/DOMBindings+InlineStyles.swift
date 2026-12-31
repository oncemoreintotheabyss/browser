import DOM
import ScriptEngineInterface

/// What the page's ``InlineStyleChecking`` has said of a document's inline styles.
struct InlineStyleChecks {
  /// The elements whose `style` attribute needs no check until markup sets it again.
  var checkedAttributes: Set<NodeID> = []

  /// Those whose attribute was blocked: they declare nothing.
  var blockedAttributes: Set<NodeID> = []

  /// The text each connected `style` element had when it was last checked.
  var sheetTexts: [NodeID: String] = [:]
}

/// The document's inline styles, each checked against its Content Security Policy as it is
/// set: a `style` element when it is connected and when its text changes after that, and a
/// `style` attribute when markup or a script's `setAttribute()` sets it. An element another
/// document made, which no policy of this one's saw, is checked as it is connected here.
/// Without the page's `InlineStyleChecking`, nothing is looked for.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#update-a-style-block
/// https://drafts.csswg.org/css-style-attr/#interpret
extension DOMBindings {
  /// Checks the connected inline styles not checked yet, in tree order: the parser's, looked
  /// for before each script runs, and a script's, after each mutation.
  func updateInlineStyles(isParserInserted: Bool = false) {
    guard host.inlineStyles != nil, let document = host.document else { return }
    let elements = host.tree.dom.descendants(of: document).filter(isStyleable)
    var sheets: Set<NodeID> = []
    for element in elements {
      if host.tree.dom.localName(of: element) == "style" {
        sheets.insert(element)
        updateStyleBlock(element, isParserInserted: isParserInserted)
      }
      checkStyleAttribute(of: element, isParserInserted: isParserInserted)
    }
    // Connecting an element again updates its style block again.
    inlineStyleChecks.sheetTexts = inlineStyleChecks.sheetTexts.filter { sheets.contains($0.key) }
  }

  /// Checks `element`'s `style` attribute again, once markup or `setAttribute()` changed it.
  func styleAttributeChanged(_ name: String, of element: NodeID) {
    guard host.inlineStyles != nil, name.asciiLowercased() == "style", isStyleable(element)
    else { return }
    inlineStyleChecks.checkedAttributes.remove(element)
    inlineStyleChecks.blockedAttributes.remove(element)
    guard host.tree.dom.nodeDocument(of: element) == host.document else { return }
    checkStyleAttribute(of: element, isParserInserted: false)
  }

  /// Takes `element`'s `style` attribute as it is: a script wrote it through `element.style`,
  /// which no policy checks.
  func styleAttributeWasWritten(on element: NodeID) {
    guard let checking = host.inlineStyles else { return }
    inlineStyleChecks.checkedAttributes.insert(element)
    inlineStyleChecks.blockedAttributes.remove(element)
    checking.styleAttributeApplies(element, in: host.tree.dom)
  }

  /// Lets the `style` attributes in `copy`, a clone of `original`, apply where the originals'
  /// do. A clone of a blocked one is checked as it is connected.
  func copyStyleAttributeChecks(from original: NodeID, to copy: NodeID) {
    guard host.inlineStyles != nil else { return }
    let dom = host.tree.dom
    let applying = inlineStyleChecks.checkedAttributes
      .subtracting(inlineStyleChecks.blockedAttributes)
    let originals = [original] + dom.descendants(of: original)
    for (element, clone) in zip(originals, [copy] + dom.descendants(of: copy))
    where applying.contains(element) {
      styleAttributeWasWritten(on: clone)
    }
  }

  private func checkStyleAttribute(of element: NodeID, isParserInserted: Bool) {
    let dom = host.tree.dom
    guard !inlineStyleChecks.checkedAttributes.contains(element),
      let value = dom.attribute(localName: "style", namespace: nil, of: element),
      let check = host.inlineStyles?.styleAttribute(
        element, value: value, isParserInserted: isParserInserted, in: dom)
    else { return }
    inlineStyleChecks.checkedAttributes.insert(element)
    if check.isBlocked { inlineStyleChecks.blockedAttributes.insert(element) }
    report(check.violations, at: element)
  }

  /// "Update a `style` block" for a connected element whose text is not the one last checked:
  /// fires `load` at it, or `error` when its policy blocks it, in a task.
  private func updateStyleBlock(_ element: NodeID, isParserInserted: Bool) {
    let dom = host.tree.dom
    let text = childTextContent(of: element)
    guard inlineStyleChecks.sheetTexts[element] != text else { return }
    inlineStyleChecks.sheetTexts[element] = text
    let type = dom.attribute(localName: "type", namespace: nil, of: element) ?? ""
    guard type.isEmpty || type.asciiLowercased() == "text/css" else { return }
    let nonce =
      cryptographicNonce(of: element)
      ?? dom.attribute(localName: "nonce", namespace: nil, of: element) ?? ""
    guard
      let check = host.inlineStyles?.styleElement(
        element, text: text, nonce: nonce, isParserInserted: isParserInserted, in: dom)
    else { return }
    report(check.violations, at: element)
    queueStyleEvent(at: element, loaded: !check.isBlocked)
  }

  private func queueStyleEvent(at element: NodeID, loaded: Bool) {
    guard let fire = shared.forProperty("fireStyleEvent") else { return }
    let arguments: [Any] = [handle(for: element), loaded ? "load" : "error"]
    guard let timers = host.timers else {
      return callFromHost(fire, withArguments: arguments)
    }
    _ = timers.startTimer(timeout: 0, isRepeating: false) { [weak self] in
      self?.callFromHost(fire, withArguments: arguments)
    }
  }

  /// Whether `node` is an element whose `style` attribute, or text as a `style` element, holds
  /// CSS.
  private func isStyleable(_ node: NodeID) -> Bool {
    let namespaces: [String?] = [.htmlNamespace, .mathMLNamespace, .svgNamespace]
    return namespaces.contains(host.tree.dom.namespaceURI(of: node))
  }
}
