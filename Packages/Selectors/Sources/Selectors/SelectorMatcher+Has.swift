// The relational pseudo-class `:has()`: Selectors Level 4, section 4.5.
//
// A relative selector is matched the way any selector is, right to left
// from a candidate for its subject, and then its first compound selector
// has to be related to the anchor. The candidates are every element the
// subject could be: below the anchor, or after it and below those.
// The matcher remembers each anchor's answer (`RelativeMatchCache`), so the
// cost is the size of that part of the tree once per anchor and selector
// list, however many elements ask about the anchor.

extension SelectorMatcher {
  /// Whether any of the relative selectors matches some element when
  /// anchored at `anchor`.
  @inlinable
  func matchesAny(_ selectors: [RelativeSelector], anchoredAt anchor: Element) -> Bool {
    for selector in selectors where matches(selector, anchoredAt: anchor) {
      return true
    }
    return false
  }

  @inlinable
  func matches(_ relative: RelativeSelector, anchoredAt anchor: Element) -> Bool {
    let isCompound = relative.selector.compounds.count == 1
    switch relative.combinator {
    case .child:
      // A compound selector can only be about a child. Anything longer may
      // have its subject anywhere below.
      return isCompound
        ? anySibling(from: tree.firstChild(of: anchor), onlyFirst: false, matches: relative, anchor)
        : anyDescendant(of: anchor, matches: relative, anchor)
    case .descendant:
      return anyDescendant(of: anchor, matches: relative, anchor)
    case .nextSibling:
      let next = tree.nextSibling(of: anchor)
      return isCompound
        ? anySibling(from: next, onlyFirst: true, matches: relative, anchor)
        : anySiblingOrDescendant(from: next, matches: relative, anchor)
    case .subsequentSibling:
      let next = tree.nextSibling(of: anchor)
      return isCompound
        ? anySibling(from: next, onlyFirst: false, matches: relative, anchor)
        : anySiblingOrDescendant(from: next, matches: relative, anchor)
    }
  }

  /// Whether `candidate` is the subject of the relative selector anchored
  /// at `anchor`.
  @inlinable
  func isSubject(
    _ candidate: Element,
    of relative: RelativeSelector,
    _ anchor: Element
  ) -> Bool {
    let subject = relative.selector.compounds.count - 1
    let relation = RelativeAnchor(combinator: relative.combinator, element: anchor)
    return match(relative.selector, compoundIndex: subject, candidate, anchor: relation) == .matched
  }

  /// Tries `first` and, unless `onlyFirst`, the siblings after it.
  @inlinable
  func anySibling(
    from first: Element?,
    onlyFirst: Bool,
    matches relative: RelativeSelector,
    _ anchor: Element
  ) -> Bool {
    var candidate = first
    while let sibling = candidate {
      if isSubject(sibling, of: relative, anchor) {
        return true
      }
      candidate = onlyFirst ? nil : tree.nextSibling(of: sibling)
    }
    return false
  }

  /// Tries `first`, the siblings after it, and everything below them.
  @inlinable
  func anySiblingOrDescendant(
    from first: Element?,
    matches relative: RelativeSelector,
    _ anchor: Element
  ) -> Bool {
    var candidate = first
    while let sibling = candidate {
      if isSubject(sibling, of: relative, anchor)
        || anyDescendant(of: sibling, matches: relative, anchor)
      {
        return true
      }
      candidate = tree.nextSibling(of: sibling)
    }
    return false
  }

  /// Tries every descendant of `root`, in tree order, without recursion: a
  /// tree may be deeper than the stack.
  @inlinable
  func anyDescendant(
    of root: Element,
    matches relative: RelativeSelector,
    _ anchor: Element
  ) -> Bool {
    var candidate = tree.firstChild(of: root)
    while let descendant = candidate {
      if isSubject(descendant, of: relative, anchor) {
        return true
      }
      candidate = tree.firstChild(of: descendant) ?? nextSkippingChildren(descendant, within: root)
    }
    return false
  }

  /// The element after `element` in tree order that is not below it and is
  /// still below `root`.
  @inlinable
  func nextSkippingChildren(_ element: Element, within root: Element) -> Element? {
    var current = element
    while true {
      if let sibling = tree.nextSibling(of: current) {
        return sibling
      }
      guard let parent = tree.parent(of: current), parent != root else { return nil }
      current = parent
    }
  }
}
