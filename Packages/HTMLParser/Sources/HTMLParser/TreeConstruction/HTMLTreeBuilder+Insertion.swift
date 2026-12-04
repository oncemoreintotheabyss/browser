/// Text waiting to be inserted: consecutive character tokens that go to the same place
/// become one ``HTMLTreeEvent/insertText(_:into:)``
/// (https://html.spec.whatwg.org/multipage/parsing.html#pending-text).
struct PendingText: Sendable {
  var location: HTMLInsertionPoint
  var data: String
}

// Creating and inserting nodes
// (https://html.spec.whatwg.org/multipage/parsing.html#creating-and-inserting-nodes).
extension HTMLTreeBuilder {
  static let documentInsertionPoint = HTMLInsertionPoint(parent: .document)

  /// https://html.spec.whatwg.org/multipage/parsing.html#appropriate-place-for-inserting-a-node
  func appropriateInsertionPoint(overrideTarget: OpenElement? = nil) -> HTMLInsertionPoint {
    guard let target = overrideTarget ?? currentNode else { return Self.documentInsertionPoint }
    if isFosterParentingEnabled && target.isHTML(oneOf: ElementNames.fosterParentingTargets) {
      return fosterParentInsertionPoint
    }
    return insertionPoint(inside: target)
  }

  /// Step 3 of the appropriate place for inserting a node: content misnested in a table goes
  /// just before the table.
  private var fosterParentInsertionPoint: HTMLInsertionPoint {
    let index = openElements.lastIndex { $0.isHTML(oneOf: ElementNames.tableOrTemplate) }
    guard let index, index > 0 else {
      return openElements.first.map(insertionPoint(inside:)) ?? Self.documentInsertionPoint
    }
    let element = openElements[index]
    if element.isHTML("template") { return insertionPoint(inside: element) }
    if let parent = element.parent { return HTMLInsertionPoint(parent: parent, before: element.id) }
    return insertionPoint(inside: openElements[index - 1])
  }

  /// The end of `element`'s children, or of its template contents if it is a `template`.
  func insertionPoint(inside element: OpenElement) -> HTMLInsertionPoint {
    HTMLInsertionPoint(parent: element.templateContents ?? element.id)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#create-an-element-for-the-token
  ///
  /// The steps about custom elements, the sanitizer, and speculative parsing belong to the
  /// consumer, which creates the real element.
  mutating func createElement(
    namespace: HTMLNamespace = .html,
    localName: String,
    attributes: [HTMLTreeAttribute] = [],
    position: HTMLSourcePosition? = nil
  ) -> OpenElement {
    let id = makeNodeID()
    var element = OpenElement(
      id: id,
      namespace: namespace,
      localName: localName,
      attributes: attributes
    )
    let description = HTMLElementDescription(
      namespace: namespace,
      localName: localName,
      attributes: attributes,
      position: position,
      formOwner: namespace == .html ? formOwnerForNewElement : nil
    )
    emit(.createElement(id, description))
    if element.isHTML("template") {
      let contents = makeNodeID()
      element.templateContents = contents
      emit(.createTemplateContents(contents, template: id))
    }
    return element
  }

  /// The form element pointer, when the parser's side of the conditions for associating a
  /// new element with it holds (step 29 of creating an element for a token).
  private var formOwnerForNewElement: HTMLNodeID? {
    isParsingTemplateContents || isParsingFragment ? nil : formElementID
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-html-templates
  var isParsingTemplateContents: Bool {
    // A template is on the stack of open elements, or is the context element, exactly when
    // the stack of template insertion modes is not empty: both are pushed and popped together.
    !templateModes.isEmpty
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-an-element-at-the-adjusted-insertion-location
  /// and pushes the element onto the stack of open elements.
  @discardableResult
  mutating func insertAndPush(
    _ element: OpenElement,
    at point: HTMLInsertionPoint
  ) -> OpenElement {
    var element = element
    element.parent = point.parent
    emit(.insert(element.id, into: point))
    openElements.append(element)
    return element
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-a-foreign-element
  @discardableResult
  mutating func insertElement(
    namespace: HTMLNamespace,
    localName: String,
    attributes: [HTMLTreeAttribute],
    position: HTMLSourcePosition? = nil
  ) -> OpenElement {
    let element = createElement(
      namespace: namespace,
      localName: localName,
      attributes: attributes,
      position: position
    )
    return insertAndPush(element, at: appropriateInsertionPoint())
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-an-html-element
  @discardableResult
  mutating func insertHTMLElement(for tag: StartTag) -> OpenElement {
    let attributes = tag.attributes.map { HTMLTreeAttribute(localName: $0.name, value: $0.value) }
    return insertElement(
      namespace: .html,
      localName: tag.name,
      attributes: attributes,
      position: tag.position
    )
  }

  /// Inserts an HTML element "for a start tag token with no attributes": one the markup
  /// implied.
  @discardableResult
  mutating func insertHTMLElement(named name: String) -> OpenElement {
    insertElement(namespace: .html, localName: name, attributes: [])
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-a-character
  mutating func insertCharacter(_ scalar: Unicode.Scalar) {
    let point = appropriateInsertionPoint()
    if pendingText?.location == point {
      pendingText?.data.unicodeScalars.append(scalar)
      return
    }
    flushPendingText()
    // A document cannot have text for a child, so that text is dropped. A fragment can.
    if point.parent == .document && !isParsingFragment { return }
    pendingText = PendingText(location: point, data: String(scalar))
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#flush-pending-text
  ///
  /// The consumer does the last step: append to the text node before the insertion point if
  /// there is one, and otherwise insert a new text node.
  mutating func flushPendingText() {
    guard let text = pendingText else { return }
    pendingText = nil
    pendingEvents.append(.insertText(text.data, into: text.location))
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-a-comment
  mutating func insertComment(_ data: String, at point: HTMLInsertionPoint? = nil) {
    emit(.insertComment(data, into: point ?? appropriateInsertionPoint()))
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-a-processing-instruction
  mutating func insertProcessingInstruction(
    target: String,
    data: String,
    at point: HTMLInsertionPoint? = nil
  ) {
    let point = point ?? appropriateInsertionPoint()
    emit(.insertProcessingInstruction(target: target, data: data, into: point))
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#generic-rcdata-element-parsing-algorithm
  /// and the generic raw text element parsing algorithm.
  mutating func parseTextElement(for tag: StartTag, tokenizerState: HTMLTokenizerState) {
    insertHTMLElement(for: tag)
    tokenizer.switchState(to: tokenizerState)
    originalMode = mode
    mode = .text
  }
}
