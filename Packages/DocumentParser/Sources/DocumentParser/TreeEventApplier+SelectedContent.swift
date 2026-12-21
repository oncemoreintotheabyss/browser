import DOM
import Infra

/// Keeping `selectedcontent` elements a copy of their `select`'s selected option while
/// parsing. https://html.spec.whatwg.org/multipage/form-elements.html#the-selectedcontent-element
///
/// The standard does this from the `option` and `select` children parsed steps, from the
/// `selectedcontent` insertion and post-connection steps, and from microtasks those queue.
/// Without scripts, every update that a microtask would make is made again, with the same
/// result, by a later children parsed step, so only the synchronous steps are done here.
extension TreeEventApplier {
  /// The children parsed steps of `option` and `select`.
  func childrenParsed(_ element: NodeID, in tree: inout DocumentTree) {
    if tree.dom.isHTMLElement(element, named: "option") {
      optionChildrenParsed(element, in: &tree)
    } else if tree.dom.isHTMLElement(element, named: "select"),
      tree.dom.hasAttribute(localName: "multiple", on: element)
    {
      cloneOptionsIntoSelectedContents(of: element, in: &tree)
    }
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#the-option-element:html-element-children-parsed-steps
  private func optionChildrenParsed(_ option: NodeID, in tree: inout DocumentTree) {
    guard let select = tree.dom.nearestAncestorSelect(of: option) else { return }
    guard !tree.dom.hasAttribute(localName: "multiple", on: select) else { return }
    guard tree.dom.selectedOption(of: select) == option else { return }
    updateSelectedContents(of: select, in: &tree)
  }

  /// The insertion and post-connection steps of a `selectedcontent`: once connected inside a
  /// `select`, it shows what is selected right away. In a `select` with `multiple`, the
  /// options are cloned when the `select`'s children have been parsed instead.
  ///
  /// https://html.spec.whatwg.org/multipage/form-elements.html#the-selectedcontent-element:html-element-insertion-steps
  func selectedContentInserted(_ element: NodeID, in tree: inout DocumentTree) {
    guard tree.dom.isHTMLElement(element, named: "selectedcontent") else { return }
    guard tree.dom.isConnected(element) else { return }
    let state = tree.dom.selectedContentState(of: element)
    guard let select = state.select, !state.isDisabled else { return }
    guard !tree.dom.hasAttribute(localName: "multiple", on: select) else { return }
    updateSelectedContents(of: select, in: &tree)
  }

  /// The parsed fragment's nodes went into `target`. An `option` or `selectedcontent` among
  /// them that is now connected inside a `select` runs its insertion and post-connection
  /// steps, which bring that `select`'s `selectedcontent` elements up to date.
  ///
  /// https://html.spec.whatwg.org/multipage/form-elements.html#the-option-element:html-element-post-connection-steps
  func fragmentInserted(into target: NodeID, in tree: inout DocumentTree) {
    guard tree.dom.isConnected(target) else { return }
    var selects: [NodeID] = []
    for node in tree.dom.descendants(of: target) {
      let select: NodeID?
      if tree.dom.isHTMLElement(node, named: "option") {
        select = tree.dom.nearestAncestorSelect(of: node)
      } else if tree.dom.isHTMLElement(node, named: "selectedcontent") {
        let state = tree.dom.selectedContentState(of: node)
        select = state.isDisabled ? nil : state.select
      } else {
        select = nil
      }
      if let select, !selects.contains(select) { selects.append(select) }
    }
    for select in selects {
      if tree.dom.hasAttribute(localName: "multiple", on: select) {
        cloneOptionsIntoSelectedContents(of: select, in: &tree)
      } else {
        updateSelectedContents(of: select, in: &tree)
      }
    }
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#update-a-select's-descendant-selectedcontent-elements
  func updateSelectedContents(of select: NodeID, in tree: inout DocumentTree) {
    let selectedContents = tree.dom.enabledSelectedContents(of: select)
    guard !selectedContents.isEmpty else { return }
    let option = tree.dom.selectedOption(of: select)
    for selectedContent in selectedContents {
      guard let option else {
        try? tree.dom.replaceChildren(of: selectedContent, with: nil)
        continue
      }
      let fragment = tree.dom.createDocumentFragment(in: tree.dom.nodeDocument(of: option))
      cloneChildren(of: option, into: fragment, in: &tree)
      try? tree.dom.replaceChildren(of: selectedContent, with: fragment)
    }
  }

  /// "Clone a select's options into its descendant selectedcontent elements", in
  /// https://html.spec.whatwg.org/multipage/form-elements.html#the-selectedcontent-element
  func cloneOptionsIntoSelectedContents(of select: NodeID, in tree: inout DocumentTree) {
    let selectedContents = tree.dom.enabledSelectedContents(of: select)
    guard !selectedContents.isEmpty else { return }
    let options = tree.dom.listOfOptions(of: select)
    for selectedContent in selectedContents {
      let document = tree.dom.nodeDocument(of: selectedContent)
      let fragment = tree.dom.createDocumentFragment(in: document)
      for option in options {
        let optionClone = tree.dom.clone(option)
        cloneChildren(of: option, into: optionClone, in: &tree)
        _ = try? tree.dom.append(optionClone, to: fragment)
      }
      try? tree.dom.replaceChildren(of: selectedContent, with: fragment)
    }
  }

  /// Clones the children of `option` into `target`, leaving out elements that would load or
  /// run something.
  ///
  /// https://html.spec.whatwg.org/multipage/form-elements.html#clone-an-option's-children
  private func cloneChildren(of option: NodeID, into target: NodeID, in tree: inout DocumentTree) {
    for child in tree.dom.children(of: option) {
      let childClone = tree.dom.clone(child, subtree: true)
      _ = try? tree.dom.append(childClone, to: target)
    }
    let removed = tree.dom.descendants(of: target).filter { isRemovedFromClone($0, in: tree.dom) }
    for element in removed {
      tree.dom.remove(element)
    }
  }

  private func isRemovedFromClone(_ node: NodeID, in dom: DOMTree) -> Bool {
    if dom.isHTMLElement(node, namedOneOf: ["embed", "frame", "iframe", "object", "script"]) {
      return true
    }
    return dom.kind(of: node) == .element && dom.namespaceURI(of: node) == .svgNamespace
      && dom.localName(of: node) == "script"
  }
}
