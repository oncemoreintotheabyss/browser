// The nesting selector `&`: CSS Nesting, section 4. In the selector of a
// nested style rule it represents the elements the parent rule matches, and
// "can be desugared by replacing it with the parent style rule's selector,
// wrapped in an :is() selector". That replacement is what is done here, so
// that matching and specificity need no notion of a parent rule.

extension SelectorList {
  /// Whether `&` appears anywhere in the list, including inside the
  /// arguments of a pseudo-class.
  public var containsNestingSelector: Bool {
    selectors.contains(where: \.containsNestingSelector)
  }

  /// This list with every `&` replaced by `:is()` of the parent rule's
  /// selectors, at any depth.
  ///
  /// The parent's selectors that have a pseudo-element are left out: the
  /// nesting selector cannot represent pseudo-elements, as `:is()` cannot.
  /// `parent` must not contain `&` itself; resolve the outermost rule first
  /// and work inwards.
  ///
  /// A `&` that is never replaced matches what `:scope` matches and has a
  /// specificity of zero.
  public func replacingNestingSelector(with parent: SelectorList) -> SelectorList {
    let elements = SelectorList(parent.selectors.filter { $0.pseudoElement == nil })
    return replacingNestingSelector(withElementsOf: elements)
  }

  func replacingNestingSelector(withElementsOf parent: SelectorList) -> SelectorList {
    var result = self
    result.selectors = selectors.map { $0.replacingNestingSelector(withElementsOf: parent) }
    return result
  }
}

extension ComplexSelector {
  /// Whether `&` appears anywhere in the selector, including inside the
  /// arguments of a pseudo-class.
  public var containsNestingSelector: Bool {
    compounds.contains { compound in
      compound.subclassSelectors.contains { selector in
        switch selector {
        case .nesting: true
        case .pseudoClass(let pseudoClass): pseudoClass.containsNestingSelector
        default: false
        }
      }
    }
  }

  func replacingNestingSelector(withElementsOf parent: SelectorList) -> ComplexSelector {
    var result = self
    for index in result.compounds.indices {
      result.compounds[index].subclassSelectors = compounds[index].subclassSelectors.map {
        switch $0 {
        case .nesting:
          .pseudoClass(.matchesAny(parent))
        case .pseudoClass(let pseudoClass):
          .pseudoClass(pseudoClass.replacingNestingSelector(withElementsOf: parent))
        default:
          $0
        }
      }
    }
    return result
  }
}

extension PseudoClass {
  var containsNestingSelector: Bool {
    switch self {
    case .has(let selectors):
      selectors.contains { $0.selector.containsNestingSelector }
    case .matchesAny(let selectors), .not(let selectors), .where(let selectors):
      selectors.containsNestingSelector
    case .nthChild(_, let selectors), .nthLastChild(_, let selectors):
      selectors?.containsNestingSelector ?? false
    default:
      false
    }
  }

  func replacingNestingSelector(withElementsOf parent: SelectorList) -> PseudoClass {
    switch self {
    case .has(let selectors):
      .has(
        selectors.map {
          RelativeSelector(
            combinator: $0.combinator,
            selector: $0.selector.replacingNestingSelector(withElementsOf: parent)
          )
        }
      )
    case .matchesAny(let selectors):
      .matchesAny(selectors.replacingNestingSelector(withElementsOf: parent))
    case .not(let selectors):
      .not(selectors.replacingNestingSelector(withElementsOf: parent))
    case .nthChild(let anPlusB, let selectors):
      .nthChild(anPlusB, matching: selectors?.replacingNestingSelector(withElementsOf: parent))
    case .nthLastChild(let anPlusB, let selectors):
      .nthLastChild(anPlusB, matching: selectors?.replacingNestingSelector(withElementsOf: parent))
    case .where(let selectors):
      .where(selectors.replacingNestingSelector(withElementsOf: parent))
    default:
      self
    }
  }
}
