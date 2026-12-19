import Infra

extension SelectorMatcher {
  /// Whether the element matches every simple selector of the compound
  /// selector.
  @inlinable
  func matches(_ compound: CompoundSelector, _ element: Element) -> Bool {
    if let typeSelector = compound.typeSelector {
      guard matches(typeSelector, element) else { return false }
    } else if let namespace = compound.implicitNamespace {
      guard tree.namespace(of: element) == namespace else { return false }
    }
    for selector in compound.subclassSelectors {
      guard matches(selector, element) else { return false }
    }
    return true
  }

  /// Whether the element has the type selector's name and namespace
  /// (sections 5.1 to 5.3).
  @inlinable
  func matches(_ typeSelector: TypeSelector, _ element: Element) -> Bool {
    if let name = typeSelector.localName {
      guard hasLocalName(name, element) else { return false }
    }
    switch typeSelector.namespace {
    case .any:
      return true
    case .none:
      return tree.namespace(of: element) == nil
    case .prefixed(_, let namespace):
      return tree.namespace(of: element) == namespace
    case .unprefixed(let defaultNamespace):
      guard let defaultNamespace else { return true }
      return tree.namespace(of: element) == defaultNamespace
    }
  }

  /// Whether the element's local name is `name`: its lowercase form for an
  /// HTML element in an HTML document, and as written for any other (HTML,
  /// "Case-sensitivity of selectors").
  @inlinable
  func hasLocalName(_ name: SelectorName, _ element: Element) -> Bool {
    let localName = tree.localName(of: element)
    if localName.isIdentical(to: name.asciiLowercaseName) {
      // Either the selector's name is lowercase already, and then both
      // rules agree, or only the HTML rule accepts this.
      return name.name.isIdentical(to: name.asciiLowercaseName)
        || tree.isHTMLElementInHTMLDocument(element)
    }
    return localName.isIdentical(to: name.name) && !tree.isHTMLElementInHTMLDocument(element)
  }

  @inlinable
  func matches(_ selector: SubclassSelector, _ element: Element) -> Bool {
    switch selector {
    case .attribute(let attribute):
      return matches(attribute, element)
    case .class(let name):
      let ignoringCase = tree.isInQuirksModeDocument(element)
      return tree.hasClass(name, element, ignoringASCIICase: ignoringCase)
    case .classPrefix(let prefix):
      return hasClass(withPrefix: prefix, element)
    case .id(let name):
      return hasID(name, element)
    case .nesting:
      return isScope(element)
    case .pseudoClass(let pseudoClass):
      return matches(pseudoClass, element)
    }
  }

  /// Whether the element's ID is `name`: exactly, or without regard to
  /// ASCII case in quirks mode (section 6.7).
  @inlinable
  func hasID(_ name: String, _ element: Element) -> Bool {
    guard let id = tree.id(of: element) else { return false }
    if id.isIdentical(to: name) {
      return true
    }
    return tree.isInQuirksModeDocument(element) && id.isASCIICaseInsensitiveMatch(name)
  }

  /// Whether the element is what `:scope` represents: the scoping root, or
  /// without one the root of the document (section 8.4).
  @inlinable
  func isScope(_ element: Element) -> Bool {
    if let scope {
      return element == scope
    }
    return tree.isRoot(element)
  }
}
