import DOM
import HTMLParser

extension TreeEventApplier {
  /// https://html.spec.whatwg.org/multipage/parsing.html#create-an-element-for-the-token
  mutating func createElement(
    _ id: HTMLNodeID,
    _ description: HTMLElementDescription,
    in tree: inout DocumentTree
  ) {
    let element = tree.dom.createElement(
      localName: description.localName,
      namespace: NamespaceMapping.uri(of: description.namespace),
      in: document
    )
    for attribute in description.attributes {
      tree.dom.setAttribute(NamespaceMapping.attribute(attribute), on: element)
    }
    remember(element, as: id)
    if let form = description.formOwner {
      offerFormOwner(node(form), to: element, description)
    }
    if description.namespace == .html, description.localName == "selectedcontent" {
      hasCreatedSelectedContent = true
    }
  }

  /// The template contents are owned by the template's own document: a parsed document has
  /// no browsing context, so it is its own "appropriate template contents owner document".
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-contents
  mutating func createTemplateContents(
    _ id: HTMLNodeID,
    template: NodeID,
    in tree: inout DocumentTree
  ) {
    let contents = tree.dom.createDocumentFragment(in: document)
    tree.templateContentsByTemplate[template] = contents
    remember(contents, as: id)
  }

  mutating func insert(_ element: NodeID, at point: HTMLInsertionPoint, in tree: inout DocumentTree)
  {
    let parent = node(point.parent)
    let before = point.before.map(node)
    guard Self.insert(element, into: parent, before: before, in: &tree.dom) else { return }
    associatePendingFormOwner(of: element, insertedInto: parent, in: &tree)
    if hasCreatedSelectedContent {
      selectedContentInserted(element, in: &tree)
    }
  }

  /// Inserts a node the parser does not name again.
  func insertNew(_ node: NodeID, at point: HTMLInsertionPoint, in tree: inout DocumentTree) {
    let parent = self.node(point.parent)
    let before = point.before.map(self.node)
    Self.insert(node, into: parent, before: before, in: &tree.dom)
  }

  /// Inserts with the DOM's validity checks and reports whether the node went in.
  ///
  /// The DOM refuses an insertion that would not be a valid tree, and the parser's rule for
  /// that is to drop the node. Without scripts the tree builder never asks for one, so a
  /// debug build stops here: it means the glue or the tree builder broke the contract.
  @discardableResult
  static func insert(
    _ node: NodeID,
    into parent: NodeID,
    before: NodeID?,
    in dom: inout DOMTree
  ) -> Bool {
    do {
      try dom.insert(node, into: parent, before: before)
      return true
    } catch {
      assertionFailure("The DOM refused a parser insertion: \(error)")
      return false
    }
  }

  /// Appends to the text node just before the insertion point, if there is one.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#insert-a-character
  func insertText(_ text: String, at point: HTMLInsertionPoint, in tree: inout DocumentTree) {
    let parent = node(point.parent)
    let before = point.before.map(node)
    let previous = before.map { tree.dom.previousSibling(of: $0) } ?? tree.dom.lastChild(of: parent)
    if let previous, tree.dom.kind(of: previous) == .text {
      let existing = tree.dom.data(of: previous) ?? ""
      tree.dom.setData(existing + text, of: previous)
      return
    }
    let textNode = tree.dom.createTextNode(text, in: document)
    insertNew(textNode, at: point, in: &tree)
  }

  /// The DOM has no parser entry point for processing instructions yet, so this goes through
  /// the script-facing one, whose checks (an XML `Name` target, no `?>` in the data) the
  /// tokenizer's output already meets. A node it refuses is dropped.
  func insertProcessingInstruction(
    target: String,
    data: String,
    at point: HTMLInsertionPoint,
    in tree: inout DocumentTree
  ) {
    let instruction = try? tree.dom.createProcessingInstruction(
      target: target,
      data: data,
      in: document
    )
    guard let instruction else {
      assertionFailure("The DOM refused a processing instruction the parser made: \(target)")
      return
    }
    insertNew(instruction, at: point, in: &tree)
  }

  func insertDocumentType(
    _ name: String,
    _ publicIdentifier: String,
    _ systemIdentifier: String,
    in tree: inout DocumentTree
  ) {
    let doctype = tree.dom.createDocumentType(
      name: name,
      publicID: publicIdentifier,
      systemID: systemIdentifier,
      in: document
    )
    Self.insert(doctype, into: root, before: nil, in: &tree.dom)
  }

  /// The attributes of a repeated `<html>` or `<body>` start tag that the element lacks.
  func addAttributes(
    _ attributes: [HTMLTreeAttribute],
    to element: NodeID,
    in tree: inout DocumentTree
  ) {
    for attribute in attributes {
      tree.dom.setAttribute(NamespaceMapping.attribute(attribute), on: element)
    }
  }

  func moveChildren(from source: NodeID, into destination: NodeID, in tree: inout DocumentTree) {
    for child in tree.dom.children(of: source) {
      Self.insert(child, into: destination, before: nil, in: &tree.dom)
    }
  }

  /// "Finishes parsing the children" of an element: its children parsed steps.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#pop
  func close(_ element: NodeID, in tree: inout DocumentTree) {
    guard hasCreatedSelectedContent else { return }
    childrenParsed(element, in: &tree)
  }
}
