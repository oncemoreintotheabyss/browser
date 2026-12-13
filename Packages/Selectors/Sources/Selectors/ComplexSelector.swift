/// How two compound selectors of a complex selector are related: Selectors
/// Level 4, section 14.
public enum SelectorCombinator: Sendable, Hashable {
  /// `A > B`: B is a child of A.
  case child
  /// `A B`: B is a descendant of A.
  case descendant
  /// `A + B`: B is the next sibling of A.
  case nextSibling
  /// `A ~ B`: B is a later sibling of A.
  case subsequentSibling
}

/// A complex selector: compound selectors joined by combinators, and
/// optionally a pseudo-element of the element the last one matches.
public struct ComplexSelector: Sendable, Hashable {
  /// The compound selectors, in the order they were written. Never empty.
  /// The last one is the subject. A selector that is only a pseudo-element
  /// (`::before`) has one compound selector with nothing in it, which
  /// matches every element.
  public var compounds: [CompoundSelector]

  /// The combinators: `combinators[index]` stands between
  /// `compounds[index]` and `compounds[index + 1]`.
  public var combinators: [SelectorCombinator]

  /// The pseudo-element at the end of the selector, when there is one. The
  /// compound selectors then match its originating element.
  public var pseudoElement: PseudoElementSelector?

  public init(
    compounds: [CompoundSelector],
    combinators: [SelectorCombinator] = [],
    pseudoElement: PseudoElementSelector? = nil
  ) {
    precondition(!compounds.isEmpty, "a complex selector has a compound selector")
    precondition(combinators.count == compounds.count - 1, "one combinator between compounds")
    self.compounds = compounds
    self.combinators = combinators
    self.pseudoElement = pseudoElement
  }
}

/// A relative selector: a complex selector that starts from an anchor
/// element with a combinator (Selectors Level 4, section 3.4). `:has()`
/// takes these, and so does a nested style rule.
public struct RelativeSelector: Sendable, Hashable {
  /// How the first compound selector is related to the anchor. When none is
  /// written it is ``SelectorCombinator/descendant``.
  public var combinator: SelectorCombinator

  public var selector: ComplexSelector

  public init(combinator: SelectorCombinator, selector: ComplexSelector) {
    self.combinator = combinator
    self.selector = selector
  }
}

/// A selector list: complex selectors, any one of which may match.
public struct SelectorList: Sendable, Hashable {
  /// The complex selectors, in the order they were written.
  public var selectors: [ComplexSelector]

  /// The invalid items of a forgiving selector list (the argument of
  /// `:is()` or `:where()`), kept only to be serialized. They match
  /// nothing. Empty for every other list.
  public var forgivenSelectors: [ForgivenSelector]

  public init(_ selectors: [ComplexSelector], forgivenSelectors: [ForgivenSelector] = []) {
    self.selectors = selectors
    self.forgivenSelectors = forgivenSelectors
  }
}
