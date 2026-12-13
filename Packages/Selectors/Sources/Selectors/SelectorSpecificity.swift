/// A selector's specificity: Selectors Level 4, section 15.
///
/// The three counts are compared in order, so a specificity with more ID
/// selectors is more specific whatever the other two say. They are not
/// clamped: a count is as large as the selector makes it.
public struct SelectorSpecificity: Sendable, Hashable, Comparable {
  /// The specification's A: the number of ID selectors.
  public var identifiers: Int

  /// The specification's B: the number of class selectors, attribute
  /// selectors, and pseudo-classes.
  public var classes: Int

  /// The specification's C: the number of type selectors and
  /// pseudo-elements.
  public var types: Int

  public init(identifiers: Int, classes: Int, types: Int) {
    self.identifiers = identifiers
    self.classes = classes
    self.types = types
  }

  /// The specificity of the universal selector, and of `:where()`.
  public static let zero = SelectorSpecificity(identifiers: 0, classes: 0, types: 0)

  public static func < (left: SelectorSpecificity, right: SelectorSpecificity) -> Bool {
    if left.identifiers != right.identifiers {
      return left.identifiers < right.identifiers
    }
    if left.classes != right.classes {
      return left.classes < right.classes
    }
    return left.types < right.types
  }

  public static func + (
    left: SelectorSpecificity,
    right: SelectorSpecificity
  ) -> SelectorSpecificity {
    SelectorSpecificity(
      identifiers: left.identifiers + right.identifiers,
      classes: left.classes + right.classes,
      types: left.types + right.types
    )
  }

  public static func += (left: inout SelectorSpecificity, right: SelectorSpecificity) {
    left.identifiers += right.identifiers
    left.classes += right.classes
    left.types += right.types
  }

  /// One class selector, attribute selector, or pseudo-class.
  static let oneClass = SelectorSpecificity(identifiers: 0, classes: 1, types: 0)
}

extension SelectorList {
  /// The specificity of the most specific selector of the list, or zero for
  /// an empty list: what `:is()`, `:not()`, and `:has()` take as their own.
  ///
  /// A style rule does not use this. Its specificity for an element is that
  /// of the most specific selector of its list that matches the element, so
  /// it asks each ``ComplexSelector`` for its ``ComplexSelector/specificity``.
  public var maximumSpecificity: SelectorSpecificity {
    selectors.map(\.specificity).max() ?? .zero
  }
}

extension ComplexSelector {
  /// The selector's specificity. It is computed on every call; keep the
  /// result when it is needed more than once.
  public var specificity: SelectorSpecificity {
    var result = SelectorSpecificity.zero
    for compound in compounds {
      result += compound.specificity
    }
    if let pseudoElement {
      result += pseudoElement.specificity
    }
    return result
  }
}

extension PseudoElementSelector {
  /// A type's for each pseudo-element, the compound selector of
  /// `::slotted()`, and the pseudo-classes after it.
  var specificity: SelectorSpecificity {
    var result = SelectorSpecificity.zero
    result.types += subPseudoElement == nil ? 1 : 2
    if case .slotted(let compound) = pseudoElement {
      result += compound.specificity
    }
    for pseudoClass in pseudoClasses {
      result += pseudoClass.specificity
    }
    return result
  }
}

extension RelativeSelector {
  /// The specificity of the selector. The combinator adds nothing.
  public var specificity: SelectorSpecificity { selector.specificity }
}

extension CompoundSelector {
  var specificity: SelectorSpecificity {
    var result = SelectorSpecificity.zero
    // The universal selector is ignored.
    if let typeSelector, !typeSelector.isUniversal {
      result.types += 1
    }
    for selector in subclassSelectors {
      switch selector {
      case .attribute, .class, .classPrefix: result.classes += 1
      case .id: result.identifiers += 1
      // Outside a nested style rule there is no parent selector list, so
      // the nesting selector's specificity is zero (CSS Nesting, section 4).
      case .nesting: break
      case .pseudoClass(let pseudoClass): result += pseudoClass.specificity
      }
    }
    return result
  }
}

extension PseudoClass {
  /// One pseudo-class, except for the ones that take their specificity
  /// from their arguments.
  var specificity: SelectorSpecificity {
    switch self {
    case .has(let selectors):
      selectors.map(\.specificity).max() ?? .zero
    case .host(let compound?), .hostContext(let compound):
      .oneClass + compound.specificity
    case .matchesAny(let selectors), .not(let selectors):
      selectors.maximumSpecificity
    case .nthChild(_, let selectors), .nthLastChild(_, let selectors):
      .oneClass + (selectors?.maximumSpecificity ?? .zero)
    case .where:
      .zero
    default:
      .oneClass
    }
  }
}
