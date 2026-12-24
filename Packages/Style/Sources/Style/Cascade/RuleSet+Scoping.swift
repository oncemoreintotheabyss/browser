import DOM
import Selectors

extension RuleSet {
  /// The scope proximity of a selector in `@scope` rules that matches
  /// `element`, or nil when it does not match from any scoping root: CSS
  /// Cascading and Inheritance 6, sections 2.5 and 6.1.
  ///
  /// The roots of each scope are `element` and its ancestors that match
  /// its start, within the scope around it (whose root is `outerRoot`),
  /// with no limit between the root and `element`, inclusive. The selector
  /// matches with `:scope` as a root of the innermost scope, and the
  /// proximity is the fewest generations from such a root to `element`.
  static func scopeProximity(
    of selector: ComplexSelector,
    _ element: NodeID,
    isOriginating: Bool,
    scopes: ArraySlice<ScopeRange>,
    matcher: SelectorMatcher<DOMSelectorTree>,
    outerRoot: NodeID? = nil
  ) -> Int? {
    var scoped = matcher
    guard let range = scopes.first else {
      guard let root = outerRoot else { return nil }
      scoped.scope = root
      let isMatch =
        isOriginating
        ? scoped.matchesOriginatingElement(selector, element)
        : scoped.matches(selector, element)
      return isMatch ? generations(from: element, to: root, in: matcher) : nil
    }
    var nearest: Int?
    scoped.scope = outerRoot
    for root in ancestorsOrSelf(of: element, upTo: outerRoot, in: matcher) {
      let isRoot =
        if let start = range.start { scoped.matches(start, root) } else {
          root == range.implicitRoot
        }
      guard isRoot,
        !isLimited(element, root: root, by: range.end, matcher: matcher),
        let proximity = scopeProximity(
          of: selector, element, isOriginating: isOriginating, scopes: scopes.dropFirst(),
          matcher: matcher, outerRoot: root)
      else { continue }
      nearest = min(nearest ?? proximity, proximity)
    }
    return nearest
  }

  /// `element` and its ancestors, nearest first, up to and including
  /// `last`, or to the root when it is nil.
  private static func ancestorsOrSelf(
    of element: NodeID,
    upTo last: NodeID?,
    in matcher: SelectorMatcher<DOMSelectorTree>
  ) -> [NodeID] {
    var result: [NodeID] = []
    var current: NodeID? = element
    while let node = current {
      result.append(node)
      if node == last { break }
      current = matcher.tree.parent(of: node)
    }
    return result
  }

  /// Whether `element` or an ancestor of it, up to and including `root`,
  /// is a scoping limit: matches `end` with `:scope` as `root`.
  private static func isLimited(
    _ element: NodeID,
    root: NodeID,
    by end: SelectorList?,
    matcher: SelectorMatcher<DOMSelectorTree>
  ) -> Bool {
    guard let end else { return false }
    var scoped = matcher
    scoped.scope = root
    return ancestorsOrSelf(of: element, upTo: root, in: matcher).contains {
      scoped.matches(end, $0)
    }
  }

  private static func generations(
    from element: NodeID,
    to root: NodeID,
    in matcher: SelectorMatcher<DOMSelectorTree>
  ) -> Int {
    ancestorsOrSelf(of: element, upTo: root, in: matcher).count - 1
  }
}
