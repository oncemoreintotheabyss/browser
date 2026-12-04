extension SelectorMatcher {
  /// Matches the compound selectors of `selector` up to `compoundIndex`
  /// with that one at `element`: right to left, as section 17.3 describes.
  ///
  /// - Parameter anchor: For a relative selector, the element its first
  ///   compound selector has to be related to.
  @inlinable
  func match(
    _ selector: ComplexSelector,
    compoundIndex: Int,
    _ element: Element,
    anchor: RelativeAnchor<Element>?
  ) -> SelectorMatchResult {
    guard matches(selector.compounds[compoundIndex], element) else { return .mismatched }
    guard compoundIndex > 0 else {
      guard let anchor else { return .matched }
      return isRelated(element, to: anchor) ? .matched : .mismatched
    }
    let next = compoundIndex - 1
    switch selector.combinators[next] {
    case .child:
      guard let parent = tree.parent(of: element) else { return .noCandidateMatches }
      return match(selector, compoundIndex: next, parent, anchor: anchor)
    case .descendant:
      return matchAncestors(selector, compoundIndex: next, of: element, anchor: anchor)
    case .nextSibling:
      guard let sibling = tree.previousSibling(of: element) else { return .noSiblingMatches }
      return match(selector, compoundIndex: next, sibling, anchor: anchor)
    case .subsequentSibling:
      return matchPreviousSiblings(selector, compoundIndex: next, of: element, anchor: anchor)
    }
  }

  /// Tries the ancestors of `element`, nearest first.
  @inlinable
  func matchAncestors(
    _ selector: ComplexSelector,
    compoundIndex: Int,
    of element: Element,
    anchor: RelativeAnchor<Element>?
  ) -> SelectorMatchResult {
    var candidate = tree.parent(of: element)
    while let ancestor = candidate {
      let result = match(selector, compoundIndex: compoundIndex, ancestor, anchor: anchor)
      if result == .matched || result == .noCandidateMatches {
        return result
      }
      candidate = tree.parent(of: ancestor)
    }
    return .noCandidateMatches
  }

  /// Tries the siblings before `element`, nearest first.
  @inlinable
  func matchPreviousSiblings(
    _ selector: ComplexSelector,
    compoundIndex: Int,
    of element: Element,
    anchor: RelativeAnchor<Element>?
  ) -> SelectorMatchResult {
    var candidate = tree.previousSibling(of: element)
    while let sibling = candidate {
      let result = match(selector, compoundIndex: compoundIndex, sibling, anchor: anchor)
      if result != .mismatched {
        return result
      }
      candidate = tree.previousSibling(of: sibling)
    }
    return .noSiblingMatches
  }

  /// Whether `element`, which the first compound selector of a relative
  /// selector matched, is related to the anchor by the selector's leading
  /// combinator.
  @inlinable
  func isRelated(_ element: Element, to anchor: RelativeAnchor<Element>) -> Bool {
    switch anchor.combinator {
    case .child:
      return tree.parent(of: element) == anchor.element
    case .descendant:
      var candidate = tree.parent(of: element)
      while let ancestor = candidate {
        if ancestor == anchor.element {
          return true
        }
        candidate = tree.parent(of: ancestor)
      }
      return false
    case .nextSibling:
      return tree.previousSibling(of: element) == anchor.element
    case .subsequentSibling:
      var candidate = tree.previousSibling(of: element)
      while let sibling = candidate {
        if sibling == anchor.element {
          return true
        }
        candidate = tree.previousSibling(of: sibling)
      }
      return false
    }
  }
}
