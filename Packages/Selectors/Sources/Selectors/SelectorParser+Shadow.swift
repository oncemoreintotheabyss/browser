import CSSParser
import Infra

// The shadow tree selectors: `:host`, `:host()`, and `:host-context()` of
// CSS Scoping, section 3.2; `::slotted()` of section 3.3; and `::part()` of
// CSS Shadow Parts, section 4. They are parsed and serialized; nothing here
// matches them until trees have shadow trees.

extension SelectorParser {
  /// Parses a pseudo-element written as a function: `::part()` or
  /// `::slotted()`.
  ///
  /// - Returns: `nil` when the name is not known or the arguments are not
  ///   valid.
  func parseFunctionalPseudoElement(_ function: CSSFunction) -> PseudoElement? {
    let arguments = function.value[...]
    switch function.name.asciiLowercased() {
    case "part": return Self.parsePartNames(arguments).map { .part($0) }
    case "slotted": return parseArgumentCompound(arguments).map { .slotted($0) }
    default: return nil
    }
  }

  /// Parses the argument of `:host()` or `:host-context()`.
  func parseHost(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> CompoundSelector? {
    // The host is an element, not something a pseudo-element qualifies.
    guard !context.qualifiesPseudoElement else { return nil }
    return parseArgumentCompound(values)
  }

  /// Parses a `<compound-selector>` that is the whole argument of a
  /// pseudo-class or pseudo-element. Logical combinations inside it take
  /// compound selectors too.
  private func parseArgumentCompound(_ values: ArraySlice<CSSComponentValue>) -> CompoundSelector? {
    var context = SelectorContext()
    context.allowsPseudoElements = false
    context.compoundOnly = true
    return parseComplexSelector(values, context: context)?.compounds.first
  }

  /// Parses the argument of `::part()`: one or more identifiers between
  /// whitespace.
  private static func parsePartNames(_ values: ArraySlice<CSSComponentValue>) -> [String]? {
    var names: [String] = []
    var cursor = SelectorCursor(values)
    cursor.skipWhitespace()
    while !cursor.isAtEnd {
      guard let name = cursor.consumeIdentifier() else { return nil }
      names.append(name)
      cursor.skipWhitespace()
    }
    return names.isEmpty ? nil : names
  }
}

extension CompoundUnit {
  /// Whether the unit's pseudo-element is `::part()`, whose pseudo-classes
  /// follow their own rule.
  var qualifiesPart: Bool {
    if case .part = pseudoElement?.pseudoElement { true } else { false }
  }
}

extension PseudoElement {
  /// Whether another pseudo-element may follow this one: `::part()` and
  /// `::slotted()` stand for elements, which have pseudo-elements of their
  /// own.
  var allowsSubPseudoElement: Bool {
    switch self {
    case .part, .slotted: true
    default: false
    }
  }

  /// Whether this pseudo-element may follow `::part()` or `::slotted()`:
  /// the ones an element has, not `::selection` or another shadow one.
  var mayFollowShadowPseudoElement: Bool {
    switch self {
    case .after, .before, .fileSelectorButton, .firstLetter, .firstLine, .marker, .placeholder:
      true
    default:
      false
    }
  }
}

extension PseudoElementSelector {
  /// Whether a pseudo-class may be added: not after `::slotted()`, and not
  /// after a sub-pseudo-element.
  var mayHavePseudoClasses: Bool {
    if subPseudoElement != nil { return false }
    if case .slotted = pseudoElement { return false }
    return true
  }
}

extension PseudoClass {
  /// Whether this pseudo-class is valid after `::part()` (CSS Shadow
  /// Parts, section 4.2): any but the tree-structural ones and `:has()`,
  /// which would expose the shadow tree's structure.
  var mayQualifyPart: Bool {
    switch self {
    case .empty, .firstChild, .firstOfType, .lastChild, .lastOfType, .nthChild, .nthLastChild,
      .nthLastOfType, .nthOfType, .onlyChild, .onlyOfType, .root:
      false
    case .has, .host, .hostContext, .scope:
      false
    default:
      true
    }
  }
}
