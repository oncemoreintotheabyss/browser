extension SelectorMatcher {
  /// Whether the element has an attribute the attribute selector
  /// represents (section 6).
  @inlinable
  func matches(_ selector: AttributeSelector, _ element: Element) -> Bool {
    switch selector.namespace {
    case .any:
      return matchesAttributeInNoNamespace(selector, element)
        || matchesAttributeInAnyNamespace(selector, element)
    case .none, .unprefixed:
      return matchesAttributeInNoNamespace(selector, element)
    case .prefixed(_, let namespace):
      let name = selector.name.name
      guard let value = tree.attribute(name, namespace: namespace, of: element) else {
        return false
      }
      return selector.comparison?.matchesNamespaced(value) ?? true
    }
  }

  /// Whether the element's attribute in no namespace with the selector's
  /// name satisfies the selector. On an HTML element in an HTML document
  /// the name is compared in lowercase, and the values of the attributes
  /// HTML lists without regard to ASCII case.
  @inlinable
  func matchesAttributeInNoNamespace(_ selector: AttributeSelector, _ element: Element) -> Bool {
    let isHTML = tree.isHTMLElementInHTMLDocument(element)
    let name = isHTML ? selector.name.asciiLowercaseName : selector.name.name
    guard let value = tree.attribute(name, namespace: nil, of: element) else { return false }
    guard let comparison = selector.comparison else { return true }
    let ignoringCase = comparison.ignoresASCIICase(name: selector.name, onHTMLElement: isHTML)
    return comparison.matches(value, ignoringASCIICase: ignoringCase)
  }

  /// Whether any of the element's attributes that have a namespace and the
  /// selector's name satisfies the selector, for `[*|name]`. HTML's rules do
  /// not reach an attribute that has a namespace: its name and value are
  /// compared as they are.
  @inlinable
  func matchesAttributeInAnyNamespace(_ selector: AttributeSelector, _ element: Element) -> Bool {
    let values = tree.namespacedAttributes(selector.name.name, of: element)
    guard let comparison = selector.comparison else { return !values.isEmpty }
    return values.contains { comparison.matchesNamespaced($0) }
  }
}
