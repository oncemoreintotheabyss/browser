import CSSParser

extension SelectorParser {
  /// Parses a `<relative-selector-list>`, as for the prelude of a nested
  /// style rule.
  public func parseRelativeSelectorList(_ values: [CSSComponentValue]) -> [RelativeSelector]? {
    parseRelativeSelectorList(values[...], context: SelectorContext())
  }

  /// "Parse a relative selector" (section 17.2): a
  /// `<relative-selector-list>` from text.
  public func parseRelativeSelectorList(_ text: String) -> [RelativeSelector]? {
    reading(text).parseRelativeSelectorList(Self.componentValues(of: text))
  }

  /// Parses a `<relative-selector-list>`. One selector that is invalid
  /// makes the list invalid.
  func parseRelativeSelectorList(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> [RelativeSelector]? {
    var selectors: [RelativeSelector] = []
    for group in Self.commaSeparatedGroups(of: values) {
      guard let selector = parseRelativeSelector(group, context: context) else { return nil }
      selectors.append(selector)
    }
    return selectors
  }

  /// Parses a `<relative-selector>`: an optional combinator and a complex
  /// selector. Without a combinator it is the descendant combinator.
  private func parseRelativeSelector(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> RelativeSelector? {
    parseRelativeSelectorParts(values, context: context).map {
      RelativeSelector(combinator: $0.combinator ?? .descendant, selector: $0.selector)
    }
  }

  /// Parses a `<relative-selector>`, keeping whether a combinator was
  /// written.
  func parseRelativeSelectorParts(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> (combinator: SelectorCombinator?, selector: ComplexSelector)? {
    var cursor = SelectorCursor(values)
    cursor.skipWhitespace()
    let combinator = Self.parseCombinator(&cursor, afterWhitespace: false)
    return parseComplexSelector(&cursor, context: context).map { (combinator, $0) }
  }
}
