import CSSParser

extension SelectorParser {
  /// Parses the prelude of a nested style rule (CSS Nesting, section 3.1):
  /// a `<relative-selector-list>` in which each selector is relative to the
  /// nesting selector, unless it starts with no combinator and contains
  /// `&` itself.
  ///
  /// The result is absolute: `> .a` comes back as `& > .a` and `.a` as
  /// `& .a`, which is also how a nested rule's selector serializes. Replace
  /// the nesting selector with the parent rule's selectors, using
  /// ``SelectorList/replacingNestingSelector(with:)``, before matching.
  ///
  /// - Returns: `nil` when any selector is invalid.
  public func parseNestedSelectorList(_ values: [CSSComponentValue]) -> SelectorList? {
    var selectors: [ComplexSelector] = []
    for group in Self.commaSeparatedGroups(of: values[...]) {
      guard let parts = parseRelativeSelectorParts(group, context: SelectorContext()) else {
        return nil
      }
      if parts.combinator == nil && parts.selector.containsNestingSelector {
        selectors.append(parts.selector)
      } else {
        let combinator = parts.combinator ?? .descendant
        selectors.append(parts.selector.relative(toNestingSelectorBy: combinator))
      }
    }
    return SelectorList(selectors)
  }

  /// Parses the prelude of a nested style rule from text.
  public func parseNestedSelectorList(_ text: String) -> SelectorList? {
    reading(text).parseNestedSelectorList(Self.componentValues(of: text))
  }
}

extension ComplexSelector {
  /// This selector with `&` and `combinator` in front of it.
  fileprivate func relative(toNestingSelectorBy combinator: SelectorCombinator) -> ComplexSelector {
    ComplexSelector(
      compounds: [CompoundSelector(subclassSelectors: [.nesting])] + compounds,
      combinators: [combinator] + combinators,
      pseudoElement: pseudoElement
    )
  }
}
