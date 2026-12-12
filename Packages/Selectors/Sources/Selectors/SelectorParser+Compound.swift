import CSSParser

/// A `<complex-selector-unit>` of the grammar: a compound selector and the
/// pseudo-element that may follow it.
struct CompoundUnit {
  var compound = CompoundSelector()
  var pseudoElement: PseudoElementSelector?

  /// Whether nothing has been parsed into the unit. An empty selector is
  /// invalid (section 3.9).
  var isEmpty: Bool {
    compound.typeSelector == nil && compound.subclassSelectors.isEmpty && pseudoElement == nil
  }
}

extension SelectorParser {
  /// Parses a `<complex-selector-unit>`: everything up to whitespace, a
  /// combinator, or the end of the cursor's values.
  func parseCompoundUnit(
    _ cursor: inout SelectorCursor,
    context: SelectorContext
  ) -> CompoundUnit? {
    var unit = CompoundUnit()
    if Self.startsWithTypeSelector(cursor) {
      guard !context.qualifiesPseudoElement, let typeSelector = parseTypeSelector(&cursor) else {
        return nil
      }
      unit.compound.typeSelector = typeSelector
    } else {
      unit.compound.implicitNamespace = namespaces.defaultNamespace
    }
    while let next = cursor.next, !Self.endsCompound(next) {
      guard parseSubclassSelector(&cursor, into: &unit, context: context) else { return nil }
    }
    return unit.isEmpty ? nil : unit
  }

  /// Whether `value` is where a compound selector stops: whitespace or a
  /// combinator.
  private static func endsCompound(_ value: CSSComponentValue) -> Bool {
    value.isWhitespace || explicitCombinator(value.tokenKind) != nil
  }

  /// Parses one simple selector after the type selector into `unit`.
  ///
  /// - Returns: `false` when the next value starts no simple selector that
  ///   is valid here.
  private func parseSubclassSelector(
    _ cursor: inout SelectorCursor,
    into unit: inout CompoundUnit,
    context: SelectorContext
  ) -> Bool {
    guard let next = cursor.next else { return false }
    if next.tokenKind == .colon {
      return parsePseudoSelector(&cursor, into: &unit, context: context)
    }
    // Only pseudo-classes come after a pseudo-element.
    guard unit.pseudoElement == nil, !context.qualifiesPseudoElement else { return false }
    guard let selector = parseSubclassSelector(startingWith: next, &cursor) else { return false }
    unit.compound.subclassSelectors.append(selector)
    return true
  }

  /// Parses an ID selector, a class selector, an attribute selector, or the
  /// nesting selector. `next` is the cursor's next value.
  private func parseSubclassSelector(
    startingWith next: CSSComponentValue,
    _ cursor: inout SelectorCursor
  ) -> SubclassSelector? {
    switch next {
    case .token(let token):
      switch token.kind {
      case .hash(let name, isID: true):
        cursor.consume()
        return .id(name)
      case .delimiter("."):
        cursor.consume()
        guard let name = cursor.consumeIdentifier() else { return nil }
        // `.foo-*`: a class prefix selector (Selectors Level 5, section 2.1).
        // After any other name, `*` is a universal selector out of place.
        if name.hasSuffix("-"), cursor.isDelimiter("*") {
          cursor.consume()
          return .classPrefix(name)
        }
        return .class(name)
      case .delimiter("&"):
        cursor.consume()
        return .nesting
      default:
        return nil
      }
    case .block(let block) where block.kind == .squareBracket:
      cursor.consume()
      return parseAttributeSelector(block.value).map { .attribute($0) }
    default:
      return nil
    }
  }
}
