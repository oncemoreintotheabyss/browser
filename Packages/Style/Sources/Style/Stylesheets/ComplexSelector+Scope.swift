import Selectors

extension ComplexSelector {
  /// Whether `:scope` appears anywhere in the selector, including inside
  /// the arguments of a pseudo-class: such a selector in an `@scope` rule
  /// is not made relative to the scoping root (CSS Cascading and
  /// Inheritance 6, section 2.5.2).
  var containsScope: Bool {
    compounds.contains { compound in
      compound.subclassSelectors.contains { selector in
        guard case .pseudoClass(let pseudoClass) = selector else { return false }
        return pseudoClass.containsScope
      }
    }
  }
}

extension PseudoClass {
  fileprivate var containsScope: Bool {
    switch self {
    case .scope:
      true
    case .has(let selectors):
      selectors.contains { $0.selector.containsScope }
    case .matchesAny(let list), .not(let list), .where(let list):
      list.selectors.contains(where: \.containsScope)
    case .nthChild(_, let list), .nthLastChild(_, let list):
      list?.selectors.contains(where: \.containsScope) ?? false
    default:
      false
    }
  }
}
