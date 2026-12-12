import CSSParser

// "Serialize a group of selectors" and "serialize a selector" of the CSS
// Object Model: <https://drafts.csswg.org/cssom/#serializing-selectors>.

extension SelectorList {
  /// "Serialize a group of selectors": the text of the list, as
  /// `selectorText` gives it. Parsing it again gives a list that matches
  /// the same elements and serializes the same. The items of a forgiving
  /// selector list that were invalid are written back as they were.
  public var serialization: String {
    var items = selectors.map(\.serialization)
    for forgiven in forgivenSelectors.sorted(by: { $0.position < $1.position }) {
      items.insert(forgiven.text, at: min(forgiven.position, items.count))
    }
    return items.joined(separator: ", ")
  }
}

extension ComplexSelector {
  /// "Serialize a selector".
  public var serialization: String {
    var result = ""
    for (index, compound) in compounds.enumerated() {
      let isLast = index == compounds.count - 1
      result += compound.serialization(beforePseudoElement: isLast && pseudoElement != nil)
      if !isLast {
        result += combinators[index].serialization
      }
    }
    if let pseudoElement {
      result += pseudoElement.serialization
    }
    return result
  }
}

extension RelativeSelector {
  /// The combinator, unless it is the descendant combinator, and the
  /// selector.
  public var serialization: String {
    let prefix = combinator == .descendant ? "" : String(combinator.serialization.dropFirst())
    return prefix + selector.serialization
  }
}

extension SelectorCombinator {
  /// The combinator with a space on either side, or the one space that is
  /// the descendant combinator.
  var serialization: String {
    switch self {
    case .child: " > "
    case .descendant: " "
    case .nextSibling: " + "
    case .subsequentSibling: " ~ "
    }
  }
}

extension CompoundSelector {
  /// The compound selector's simple selectors, one after another. A
  /// universal selector that says nothing, one without a namespace prefix,
  /// is left out when anything else is there.
  ///
  /// - Parameter beforePseudoElement: Whether a pseudo-element follows, so
  ///   that a compound selector with nothing in it is written as nothing.
  func serialization(beforePseudoElement: Bool) -> String {
    var result = ""
    if let typeSelector, !(typeSelector.isRedundantUniversal && !subclassSelectors.isEmpty) {
      result += typeSelector.serialization
    }
    for selector in subclassSelectors {
      result += selector.serialization
    }
    return result.isEmpty && !beforePseudoElement ? "*" : result
  }
}

extension TypeSelector {
  /// Whether this is a universal selector without a namespace prefix.
  var isRedundantUniversal: Bool {
    if case .unprefixed = namespace { isUniversal } else { false }
  }

  var serialization: String {
    namespace.serialization + (localName.map { CSSSerialization.identifier($0.name) } ?? "*")
  }
}

extension SelectorNamespace {
  /// What is written before the name of a type selector.
  var serialization: String {
    switch self {
    case .any: "*|"
    case .none: "|"
    case .prefixed(let prefix, _): CSSSerialization.identifier(prefix) + "|"
    case .unprefixed: ""
    }
  }
}

extension SubclassSelector {
  var serialization: String {
    switch self {
    case .attribute(let attribute): attribute.serialization
    case .class(let name): "." + CSSSerialization.identifier(name)
    case .classPrefix(let prefix): "." + CSSSerialization.identifier(prefix) + "*"
    case .id(let name): "#" + CSSSerialization.identifier(name)
    case .nesting: "&"
    case .pseudoClass(let pseudoClass): pseudoClass.serialization
    }
  }
}

extension AttributeSelector {
  var serialization: String {
    // An attribute in no namespace is written without a prefix.
    var result = "[" + (namespace == .none ? "" : namespace.serialization)
    result += CSSSerialization.identifier(name.name)
    if let comparison {
      result += comparison.matcher.serialization + CSSSerialization.string(comparison.value)
      switch comparison.caseSensitivity {
      case .documentLanguage: break
      case .insensitive: result += " i"
      case .sensitive: result += " s"
      }
    }
    return result + "]"
  }
}

extension AttributeSelector.Matcher {
  var serialization: String {
    switch self {
    case .dashMatch: "|="
    case .equals: "="
    case .includes: "~="
    case .prefix: "^="
    case .substring: "*="
    case .suffix: "$="
    }
  }
}

extension PseudoElementSelector {
  /// Two colons and the name, whichever way it was written, and then the
  /// pseudo-classes and the sub-pseudo-element.
  var serialization: String {
    let subPseudoElement = subPseudoElement.map { "::" + $0.serialization } ?? ""
    return "::" + pseudoElement.serialization + pseudoClasses.map(\.serialization).joined()
      + subPseudoElement
  }
}

extension PseudoElement {
  /// The name and, for a functional pseudo-element, its arguments.
  var serialization: String {
    let name = CSSSerialization.identifier(name)
    switch self {
    case .part(let names):
      return name + "(" + names.map(CSSSerialization.identifier).joined(separator: " ") + ")"
    case .slotted(let compound):
      return name + "(" + compound.serialization(beforePseudoElement: false) + ")"
    default:
      return name
    }
  }
}
