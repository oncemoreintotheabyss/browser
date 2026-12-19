import CSSParser
import Infra

extension SelectorParser {
  /// Parses a `<pseudo-class-selector>` or a `<pseudo-element-selector>`
  /// into `unit`. The cursor is at its first colon. No whitespace is
  /// allowed between the colons and the name.
  ///
  /// - Returns: `false` when it is not known, or not valid here.
  func parsePseudoSelector(
    _ cursor: inout SelectorCursor,
    into unit: inout CompoundUnit,
    context: SelectorContext
  ) -> Bool {
    cursor.consume()
    if cursor.kind() == .colon {
      cursor.consume()
      if let name = cursor.consumeIdentifier() {
        return add(Self.pseudoElement(named: name.asciiLowercased()), to: &unit, context: context)
      }
      guard case .function(let function) = cursor.next else { return false }
      cursor.consume()
      return add(parseFunctionalPseudoElement(function), to: &unit, context: context)
    }
    if let name = cursor.consumeIdentifier()?.asciiLowercased() {
      // The legacy names are never pseudo-classes (section 16).
      if let legacy = Self.legacyPseudoElement(named: name) {
        return add(legacy, to: &unit, context: context)
      }
      return add(Self.pseudoClass(named: name), to: &unit, context: context)
    }
    guard case .function(let function) = cursor.next else { return false }
    cursor.consume()
    var argumentContext = context
    argumentContext.qualifiesPseudoElement =
      context.qualifiesPseudoElement || unit.pseudoElement != nil
    argumentContext.qualifiesPart = context.qualifiesPart || unit.qualifiesPart
    let pseudoClass = parseFunctionalPseudoClass(function, context: argumentContext)
    return add(pseudoClass, to: &unit, context: context)
  }

  /// Adds a pseudo-element to `unit`, when one is allowed there. A second
  /// one only after `::part()` or `::slotted()` (section 3.6.4), and
  /// nothing after that.
  private func add(
    _ pseudoElement: PseudoElement?,
    to unit: inout CompoundUnit,
    context: SelectorContext
  ) -> Bool {
    guard let pseudoElement, context.allowsPseudoElements else { return false }
    guard let current = unit.pseudoElement else {
      unit.pseudoElement = PseudoElementSelector(pseudoElement: pseudoElement)
      return true
    }
    guard current.pseudoElement.allowsSubPseudoElement, current.subPseudoElement == nil,
      pseudoElement.mayFollowShadowPseudoElement
    else { return false }
    unit.pseudoElement?.subPseudoElement = pseudoElement
    return true
  }

  /// Adds a pseudo-class to `unit`: to its pseudo-element when it has one,
  /// and otherwise to its compound selector.
  private func add(
    _ pseudoClass: PseudoClass?,
    to unit: inout CompoundUnit,
    context: SelectorContext
  ) -> Bool {
    guard let pseudoClass, unit.pseudoElement?.mayHavePseudoClasses ?? true else { return false }
    let qualifiesPseudoElement = context.qualifiesPseudoElement || unit.pseudoElement != nil
    let qualifiesPart = context.qualifiesPart || unit.qualifiesPart
    if qualifiesPart
      ? !pseudoClass.mayQualifyPart
      : qualifiesPseudoElement && !pseudoClass.mayQualifyPseudoElement
    {
      return false
    }
    if unit.pseudoElement == nil {
      unit.compound.subclassSelectors.append(.pseudoClass(pseudoClass))
    } else {
      unit.pseudoElement?.pseudoClasses.append(pseudoClass)
    }
    return true
  }

  /// The pseudo-class without arguments called `name`, which is lowercase.
  static func pseudoClass(named name: String) -> PseudoClass? {
    switch name {
    case "empty": .empty
    case "first-child": .firstChild
    case "first-of-type": .firstOfType
    case "heading": .heading(levels: nil)
    case "host": .host(nil)
    case "last-child": .lastChild
    case "last-of-type": .lastOfType
    case "only-child": .onlyChild
    case "only-of-type": .onlyOfType
    case "root": .root
    case "scope": .scope
    default: ElementState(rawValue: name).map { .state($0) }
    }
  }

  /// The pseudo-element called `name`, which is lowercase.
  static func pseudoElement(named name: String) -> PseudoElement? {
    switch name {
    case "after": .after
    case "before": .before
    case "file-selector-button": .fileSelectorButton
    case "first-letter": .firstLetter
    case "first-line": .firstLine
    case "marker": .marker
    case "placeholder": .placeholder
    case "selection": .selection
    default: name.hasPrefix("-webkit-") ? .unknownWebKit(name) : nil
    }
  }

  /// The Level 2 pseudo-element that may be written with one colon
  /// (section 3.6.1), when `name`, which is lowercase, is one.
  static func legacyPseudoElement(named name: String) -> PseudoElement? {
    switch name {
    case "after": .after
    case "before": .before
    case "first-letter": .firstLetter
    case "first-line": .firstLine
    default: nil
    }
  }
}

extension PseudoClass {
  /// Whether this pseudo-class is valid after a pseudo-element (section
  /// 3.6.3): a user action pseudo-class, or a logical combination, whose
  /// arguments were held to the same rule when they were parsed.
  var mayQualifyPseudoElement: Bool {
    switch self {
    case .state(let state): state.isUserAction
    case .matchesAny, .not, .where: true
    default: false
    }
  }
}
