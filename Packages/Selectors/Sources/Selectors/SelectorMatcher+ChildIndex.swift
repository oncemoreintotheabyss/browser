import CSSParser

// The child-indexed pseudo-classes: Selectors Level 4, sections 13.3 and
// 13.4. An index is counted by walking the siblings each time it is asked
// for; nothing is cached.

extension SelectorMatcher {
  /// Whether the element is among the An+Bth of its inclusive siblings that
  /// match `selectors` (all of them when that is `nil`), for
  /// `:nth-child()` and `:nth-last-child()`.
  ///
  /// - Parameter fromEnd: Whether to count backwards from the last sibling.
  @inlinable
  func isAtIndex(
    _ anPlusB: CSSAnPlusB,
    _ element: Element,
    among selectors: SelectorList?,
    fromEnd: Bool
  ) -> Bool {
    guard let selectors else {
      return anPlusB.contains(index(of: element, fromEnd: fromEnd) { _ in true })
    }
    // An element that does not match the selectors is not in the list.
    guard matches(selectors, element) else { return false }
    return anPlusB.contains(index(of: element, fromEnd: fromEnd) { matches(selectors, $0) })
  }

  /// The element's index among its inclusive siblings of the same type, for
  /// `:nth-of-type()` and `:nth-last-of-type()`.
  @inlinable
  func indexAmongSameType(_ element: Element, fromEnd: Bool) -> Int {
    let localName = tree.localName(of: element)
    let namespace = tree.namespace(of: element)
    return index(of: element, fromEnd: fromEnd) {
      tree.localName(of: $0) == localName && tree.namespace(of: $0) == namespace
    }
  }

  /// Whether a sibling before the element (after it, with `fromEnd`) has
  /// its type: the same local name and namespace.
  @inlinable
  func hasSiblingOfSameType(_ element: Element, fromEnd: Bool) -> Bool {
    indexAmongSameType(element, fromEnd: fromEnd) > 1
  }

  /// One more than the number of siblings before the element (after it,
  /// with `fromEnd`) that `counts` accepts: the element's index, from 1.
  @inlinable
  func index(of element: Element, fromEnd: Bool, counting counts: (Element) -> Bool) -> Int {
    var index = 1
    var candidate = fromEnd ? tree.nextSibling(of: element) : tree.previousSibling(of: element)
    while let sibling = candidate {
      if counts(sibling) {
        index += 1
      }
      candidate = fromEnd ? tree.nextSibling(of: sibling) : tree.previousSibling(of: sibling)
    }
    return index
  }
}

extension CSSAnPlusB {
  /// Whether `index` is `step × n + offset` for some integer `n` of zero or
  /// more (CSS Syntax Level 3, section 6).
  @inlinable
  func contains(_ index: Int) -> Bool {
    let (distance, overflow) = index.subtractingReportingOverflow(offset)
    guard !overflow else { return false }
    guard step != 0 else { return distance == 0 }
    // `Int.min / -1` overflows, and no index is that far from its offset.
    guard distance != .min else { return false }
    return distance % step == 0 && distance / step >= 0
  }
}
