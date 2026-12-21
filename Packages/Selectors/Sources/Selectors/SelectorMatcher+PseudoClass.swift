extension SelectorMatcher {
  @inlinable
  func matches(_ pseudoClass: PseudoClass, _ element: Element) -> Bool {
    switch pseudoClass {
    case .customState(let name):
      tree.hasCustomState(name, element)
    case .dir(let direction):
      hasDirectionality(direction, element)
    case .empty:
      tree.isEmpty(element)
    case .firstChild:
      tree.previousSibling(of: element) == nil
    case .firstOfType:
      !hasSiblingOfSameType(element, fromEnd: false)
    case .has(let selectors):
      relativeMatches.answer(selectors, anchoredAt: element) {
        matchesAny(selectors, anchoredAt: element)
      }
    case .host, .hostContext:
      // Only an element of a shadow tree sees its host, and no tree here
      // has shadow trees yet.
      false
    case .heading(let levels):
      tree.headingLevel(of: element).map { level in levels?.contains(level) ?? true } ?? false
    case .lang(let ranges):
      LanguageRange.anyMatches(ranges, tag: tree.language(of: element) ?? "")
    case .lastChild:
      tree.nextSibling(of: element) == nil
    case .lastOfType:
      !hasSiblingOfSameType(element, fromEnd: true)
    case .matchesAny(let selectors), .where(let selectors):
      matches(selectors, element)
    case .not(let selectors):
      !matches(selectors, element)
    case .nthChild(let anPlusB, let selectors):
      isAtIndex(anPlusB, element, among: selectors, fromEnd: false)
    case .nthLastChild(let anPlusB, let selectors):
      isAtIndex(anPlusB, element, among: selectors, fromEnd: true)
    case .nthLastOfType(let anPlusB):
      anPlusB.contains(indexAmongSameType(element, fromEnd: true))
    case .nthOfType(let anPlusB):
      anPlusB.contains(indexAmongSameType(element, fromEnd: false))
    case .onlyChild:
      tree.previousSibling(of: element) == nil && tree.nextSibling(of: element) == nil
    case .onlyOfType:
      !hasSiblingOfSameType(element, fromEnd: false)
        && !hasSiblingOfSameType(element, fromEnd: true)
    case .root:
      tree.isRoot(element)
    case .scope:
      isScope(element)
    case .state(let state):
      tree.hasState(state, element)
    }
  }

  /// Whether the element's directionality is what `:dir()` names (section
  /// 7.1). A name other than `ltr` and `rtl` matches nothing.
  @inlinable
  func hasDirectionality(_ direction: String, _ element: Element) -> Bool {
    switch direction {
    case "ltr": tree.directionality(of: element) == .leftToRight
    case "rtl": tree.directionality(of: element) == .rightToLeft
    default: false
    }
  }
}
