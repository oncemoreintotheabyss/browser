import CSSParser

extension SelectorParser {
  /// Parses a `<complex-selector>` that fills `values`.
  func parseComplexSelector(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> ComplexSelector? {
    var cursor = SelectorCursor(values)
    cursor.skipWhitespace()
    return parseComplexSelector(&cursor, context: context)
  }

  /// Parses a `<complex-selector>` up to the end of the cursor's values.
  func parseComplexSelector(
    _ cursor: inout SelectorCursor,
    context: SelectorContext
  ) -> ComplexSelector? {
    var compounds: [CompoundSelector] = []
    var combinators: [SelectorCombinator] = []
    while true {
      guard let unit = parseCompoundUnit(&cursor, context: context) else { return nil }
      compounds.append(unit.compound)
      let hadWhitespace = cursor.skipWhitespace()
      if cursor.isAtEnd {
        return ComplexSelector(
          compounds: compounds,
          combinators: combinators,
          pseudoElement: unit.pseudoElement
        )
      }
      // Nothing follows a pseudo-element (section 3.6.5), and what
      // qualifies a pseudo-element is a compound selector.
      guard unit.pseudoElement == nil, !context.qualifiesPseudoElement, !context.compoundOnly
      else { return nil }
      guard let combinator = Self.parseCombinator(&cursor, afterWhitespace: hadWhitespace) else {
        return nil
      }
      combinators.append(combinator)
    }
  }

  /// Parses a `<combinator>`, or the whitespace that stands for the
  /// descendant combinator, and the whitespace after it.
  ///
  /// - Returns: `nil` when the next value is neither a combinator nor, with
  ///   whitespace before it, the start of another compound selector.
  static func parseCombinator(
    _ cursor: inout SelectorCursor,
    afterWhitespace: Bool
  ) -> SelectorCombinator? {
    guard let combinator = explicitCombinator(cursor.kind()) else {
      return afterWhitespace ? .descendant : nil
    }
    cursor.consume()
    cursor.skipWhitespace()
    return combinator
  }

  /// The combinator a token stands for, or `nil` for any other token.
  static func explicitCombinator(_ kind: CSSToken.Kind?) -> SelectorCombinator? {
    switch kind {
    case .delimiter(">"): .child
    case .delimiter("+"): .nextSibling
    case .delimiter("~"): .subsequentSibling
    default: nil
    }
  }
}
