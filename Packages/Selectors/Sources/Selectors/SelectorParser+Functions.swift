import CSSParser

extension SelectorParser {
  /// Parses a pseudo-class written as a function.
  ///
  /// - Returns: `nil` when the name is not known or the arguments are not
  ///   valid.
  func parseFunctionalPseudoClass(
    _ function: CSSFunction,
    context: SelectorContext
  ) -> PseudoClass? {
    let arguments = function.value[...]
    switch function.name.asciiLowercased() {
    case "dir": return Self.parseDirection(arguments)
    case "has": return parseHas(arguments, context: context)
    case "is":
      return parseForgivingSelectorList(arguments, context: context).map { .matchesAny($0) }
    case "lang": return Self.parseLanguageRanges(arguments)
    case "not": return parseNegation(arguments, context: context)
    case "nth-child":
      return parseNth(arguments, context: context).map { .nthChild($0.0, matching: $0.1) }
    case "nth-last-child":
      return parseNth(arguments, context: context).map { .nthLastChild($0.0, matching: $0.1) }
    case "nth-last-of-type": return CSSAnPlusB(Array(arguments)).map { .nthLastOfType($0) }
    case "nth-of-type": return CSSAnPlusB(Array(arguments)).map { .nthOfType($0) }
    case "state": return Self.parseCustomState(arguments)
    case "where": return parseForgivingSelectorList(arguments, context: context).map { .where($0) }
    default: return nil
    }
  }

  /// Parses a `<complex-real-selector-list>` that is the argument of a
  /// pseudo-class: no pseudo-elements.
  ///
  /// - Returns: `nil` when any selector is invalid, or there is none.
  func parseArgumentSelectorList(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> SelectorList? {
    var argumentContext = context
    argumentContext.allowsPseudoElements = false
    return parseSelectorList(values, context: argumentContext)
  }

  /// Parses the argument of `:not()`: a `<complex-real-selector-list>`. As
  /// in `:is()`, a default namespace does not limit the subject of each
  /// selector (section 4.3).
  private func parseNegation(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> PseudoClass? {
    let selectors = Self.commaSeparatedGroups(of: values).map {
      parseLogicalArgument($0, context: context)
    }
    let valid = selectors.compactMap(\.self)
    return valid.count == selectors.count ? .not(SelectorList(valid)) : nil
  }

  /// "Parse as a forgiving selector list" (section 16.1): the selectors of
  /// the list that are valid. It may be empty.
  ///
  /// - Returns: `nil` when the argument holds a bad token, which no
  ///   forgiving is for.
  func parseForgivingSelectorList(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> SelectorList? {
    guard !Self.containsBadToken(values) else { return nil }
    let selectors = Self.commaSeparatedGroups(of: values).compactMap {
      parseLogicalArgument($0, context: context)
    }
    return SelectorList(selectors)
  }

  /// Parses one `<complex-real-selector>` of the argument of `:is()`,
  /// `:where()`, or `:not()`: no pseudo-elements, and a default namespace
  /// does not limit its subject unless it has a type selector (section 4.2).
  private func parseLogicalArgument(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> ComplexSelector? {
    var argumentContext = context
    argumentContext.allowsPseudoElements = false
    guard var selector = parseComplexSelector(values, context: argumentContext) else { return nil }
    selector.compounds[selector.compounds.count - 1].implicitNamespace = nil
    return selector
  }

  /// Parses the argument of `:has()`: a `<relative-selector-list>`, without
  /// pseudo-elements and without another `:has()` (section 4.5).
  private func parseHas(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> PseudoClass? {
    // What qualifies a pseudo-element is a compound selector, and the
    // arguments of `:has()` never are.
    guard context.allowsHas, !context.qualifiesPseudoElement else { return nil }
    var argumentContext = context
    argumentContext.allowsHas = false
    argumentContext.allowsPseudoElements = false
    return parseRelativeSelectorList(values, context: argumentContext).map { .has($0) }
  }

  /// Parses the argument of `:nth-child()` and `:nth-last-child()`: an An+B
  /// and optionally `of` and a selector list (section 13.3.1).
  private func parseNth(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> (CSSAnPlusB, SelectorList?)? {
    let ofIndex = values.firstIndex {
      if case .identifier(let name) = $0.tokenKind { name.asciiLowercased() == "of" } else { false }
    }
    guard let ofIndex else {
      return CSSAnPlusB(Array(values)).map { ($0, nil) }
    }
    // Something that is counted among its siblings is not a pseudo-element.
    guard !context.qualifiesPseudoElement,
      let anPlusB = CSSAnPlusB(Array(values[..<ofIndex])),
      let selectors = parseArgumentSelectorList(values[(ofIndex + 1)...], context: context)
    else { return nil }
    return (anPlusB, selectors)
  }

  /// Parses the argument of `:dir()`: one identifier (section 7.1).
  private static func parseDirection(_ values: ArraySlice<CSSComponentValue>) -> PseudoClass? {
    var cursor = SelectorCursor(values)
    cursor.skipWhitespace()
    guard let direction = cursor.consumeIdentifier() else { return nil }
    cursor.skipWhitespace()
    return cursor.isAtEnd ? .dir(direction.asciiLowercased()) : nil
  }

  /// Parses the argument of `:state()`: one identifier, kept as written
  /// (HTML Standard, section 4.16.3).
  private static func parseCustomState(_ values: ArraySlice<CSSComponentValue>) -> PseudoClass? {
    var cursor = SelectorCursor(values)
    cursor.skipWhitespace()
    guard let name = cursor.consumeIdentifier() else { return nil }
    cursor.skipWhitespace()
    return cursor.isAtEnd ? .customState(name) : nil
  }

  /// Parses the argument of `:lang()`: language ranges between commas, each
  /// an identifier or a string (section 7.2).
  private static func parseLanguageRanges(_ values: ArraySlice<CSSComponentValue>) -> PseudoClass? {
    var ranges: [String] = []
    for group in commaSeparatedGroups(of: values) {
      var cursor = SelectorCursor(group)
      cursor.skipWhitespace()
      switch cursor.kind() {
      case .identifier(let range), .string(let range): ranges.append(range)
      default: return nil
      }
      cursor.consume()
      cursor.skipWhitespace()
      guard cursor.isAtEnd else { return nil }
    }
    return .lang(ranges)
  }
}
