/// A parsed selector that can say whether an element matches it: what
/// `Element.matches()` and `Element.closest()` need, supplied by the caller.
///
/// This package does not depend on the Selectors package. The bindings
/// parse the selector string with it (throwing ``DOMError/syntax`` when it does
/// not parse), and pass a conformer that holds the parsed list and matches it
/// through a `SelectorTree` conformance for `DOMTree`. See the package's
/// `AGENT.md`, "Selectors reach the tree through a protocol".
///
/// https://dom.spec.whatwg.org/#dom-element-matches
public protocol ElementSelector {
  /// Whether `element` matches, with `scopingRoot` as the element `:scope`
  /// stands for.
  ///
  /// https://drafts.csswg.org/selectors-4/#match-a-selector-against-an-element
  func matches(_ element: NodeID, scopingRoot: NodeID, in tree: DOMTree) -> Bool
}

extension DOMTree {
  /// Whether `element` matches `selector`, with `element` as the scoping
  /// root, as `Element.matches()` decides. False when `element` is not an
  /// element.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-matches
  public func matches(_ element: NodeID, selector: some ElementSelector) -> Bool {
    guard kind(of: element) == .element else { return false }
    return selector.matches(element, scopingRoot: element, in: self)
  }

  /// The first of `element` and its ancestors that is an element and matches
  /// `selector`, with `element` as the scoping root, as `Element.closest()`
  /// returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-closest
  public func closest(_ element: NodeID, matching selector: some ElementSelector) -> NodeID? {
    guard kind(of: element) == .element else { return nil }
    var current: NodeID? = element
    while let candidate = current, kind(of: candidate) == .element {
      if selector.matches(candidate, scopingRoot: element, in: self) { return candidate }
      current = parent(of: candidate)
    }
    return nil
  }
}
