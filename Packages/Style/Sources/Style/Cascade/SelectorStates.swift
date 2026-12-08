import Selectors

/// The host states a selector depends on, anywhere in it: inside `:is()`,
/// `:not()`, `:where()`, `:has()`, `:nth-child(… of S)`, and after a
/// pseudo-element. A change to a state no rule mentions cannot change a
/// style, so the embedder need not restyle for it.
extension ComplexSelector {
  var elementStates: Set<ElementState> {
    var states = compounds.reduce(into: Set<ElementState>()) { $0.formUnion($1.elementStates) }
    for pseudoClass in pseudoElement?.pseudoClasses ?? [] {
      states.formUnion(pseudoClass.elementStates)
    }
    return states
  }
}

extension CompoundSelector {
  var elementStates: Set<ElementState> {
    subclassSelectors.reduce(into: Set<ElementState>()) { states, selector in
      if case .pseudoClass(let pseudoClass) = selector {
        states.formUnion(pseudoClass.elementStates)
      }
    }
  }
}

extension PseudoClass {
  var elementStates: Set<ElementState> {
    switch self {
    case .state(let state): [state]
    case .matchesAny(let list), .not(let list), .where(let list): list.elementStates
    case .nthChild(_, let list), .nthLastChild(_, let list): list?.elementStates ?? []
    case .has(let relatives):
      relatives.reduce(into: Set<ElementState>()) { $0.formUnion($1.selector.elementStates) }
    default: []
    }
  }
}

extension SelectorList {
  var elementStates: Set<ElementState> {
    selectors.reduce(into: Set<ElementState>()) { $0.formUnion($1.elementStates) }
  }
}
