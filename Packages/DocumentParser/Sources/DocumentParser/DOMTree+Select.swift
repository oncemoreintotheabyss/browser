import DOM
import Infra

/// What the `select` element's algorithms read from the tree: its list of options, which
/// option is selected, and its nearest ancestor `select`.
///
/// Options keep no selectedness state of their own here: without scripts, an option's
/// selectedness is decided by attributes alone, so it is worked out from the tree when
/// needed. These are reads on `DOMTree` rather than a struct holding one, so that nothing
/// keeps a second reference to the tree's storage while it is being mutated.
///
/// https://html.spec.whatwg.org/multipage/form-elements.html#the-select-element
extension DOMTree {
  func isHTMLElement(_ node: NodeID, named localName: String) -> Bool {
    kind(of: node) == .element && namespaceURI(of: node) == String.htmlNamespace
      && self.localName(of: node) == localName
  }

  func isHTMLElement(_ node: NodeID, namedOneOf localNames: Set<String>) -> Bool {
    guard kind(of: node) == .element, namespaceURI(of: node) == String.htmlNamespace,
      let localName = localName(of: node)
    else { return false }
    return localNames.contains(localName)
  }

  func hasAttribute(localName: String, on element: NodeID) -> Bool {
    attribute(localName: localName, namespace: nil, of: element) != nil
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#concept-select-option-list
  func listOfOptions(of select: NodeID) -> [NodeID] {
    var options: [NodeID] = []
    var next = following(select, within: select)
    while let node = next {
      if isHTMLElement(node, named: "option") { options.append(node) }
      if optionListSkipsDescendants(of: node, within: select) {
        next = followingSkippingDescendants(node, within: select)
      } else {
        next = following(node, within: select)
      }
    }
    return options
  }

  private func optionListSkipsDescendants(of node: NodeID, within select: NodeID) -> Bool {
    if isHTMLElement(node, namedOneOf: ["datalist", "hr", "option", "select", "selectedcontent"]) {
      return true
    }
    guard isHTMLElement(node, named: "optgroup") else { return false }
    var ancestor = parent(of: node)
    while let current = ancestor, current != select {
      if isHTMLElement(current, named: "optgroup") { return true }
      ancestor = parent(of: current)
    }
    return false
  }

  /// The option whose selectedness is true in a `select` without `multiple`, or nil.
  ///
  /// Each option starts with its selectedness set when it has a `selected` attribute, and the
  /// selectedness setting algorithm runs as each is inserted: a later selected option
  /// deselects an earlier one, and when none is selected and the display size is 1, the first
  /// enabled option is. With no scripts to change anything in between, that is the last
  /// option with a `selected` attribute, or else the first enabled option.
  ///
  /// https://html.spec.whatwg.org/multipage/form-elements.html#selectedness-setting-algorithm
  func selectedOption(of select: NodeID) -> NodeID? {
    let options = listOfOptions(of: select)
    let selected = options.last { hasAttribute(localName: "selected", on: $0) }
    if let selected { return selected }
    guard displaySize(of: select) == 1 else { return nil }
    return options.first { !isDisabledOption($0) }
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#concept-option-disabled
  func isDisabledOption(_ option: NodeID) -> Bool {
    if hasAttribute(localName: "disabled", on: option) { return true }
    guard let parent = parent(of: option), isHTMLElement(parent, named: "optgroup") else {
      return false
    }
    return hasAttribute(localName: "disabled", on: parent)
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#concept-select-size
  func displaySize(of select: NodeID) -> Int {
    let size = attribute(localName: "size", namespace: nil, of: select)
    if let size, let parsed = NonNegativeInteger.parse(size) { return parsed }
    return hasAttribute(localName: "multiple", on: select) ? 4 : 1
  }

  /// https://html.spec.whatwg.org/multipage/form-elements.html#get-the-nearest-ancestor-select
  func nearestAncestorSelect(of element: NodeID) -> NodeID? {
    var ancestorOptgroup: NodeID?
    var ancestor = parent(of: element)
    while let current = ancestor {
      if isHTMLElement(current, namedOneOf: ["datalist", "hr", "option", "selectedcontent"]) {
        return nil
      }
      if isHTMLElement(current, named: "optgroup") {
        if ancestorOptgroup != nil { return nil }
        ancestorOptgroup = current
      }
      if isHTMLElement(current, named: "select") { return current }
      ancestor = parent(of: current)
    }
    return nil
  }

  /// The nearest `select` ancestor of a `selectedcontent`, and whether the element is
  /// disabled: inside an `option`, another `selectedcontent`, or a second `select`.
  ///
  /// https://html.spec.whatwg.org/multipage/form-elements.html#recalculate-a-selectedcontent-element's-disabledness
  func selectedContentState(of selectedContent: NodeID) -> (select: NodeID?, isDisabled: Bool) {
    var nearestSelect: NodeID?
    var ancestor = parent(of: selectedContent)
    while let current = ancestor {
      if isHTMLElement(current, named: "select") {
        guard nearestSelect == nil else { return (nearestSelect, true) }
        nearestSelect = current
      } else if isHTMLElement(current, namedOneOf: ["option", "selectedcontent"]) {
        return (nearestSelect, true)
      }
      ancestor = parent(of: current)
    }
    return (nearestSelect, false)
  }

  /// The descendants of `select`, in tree order, that are `selectedcontent` elements whose
  /// disabled is false.
  func enabledSelectedContents(of select: NodeID) -> [NodeID] {
    descendants(of: select).filter {
      isHTMLElement($0, named: "selectedcontent") && !selectedContentState(of: $0).isDisabled
    }
  }
}
