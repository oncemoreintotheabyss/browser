/// Decides whether elements of a tree match selectors: "match a selector
/// against an element" (Selectors Level 4, section 17.3).
///
/// Create one for a pass over a tree and ask it about every element and
/// rule: it holds the tree, so creating it copies the tree's handle, and it
/// should not outlive a change to the tree.
///
/// It is generic over the tree and its matching code is `@inlinable`, so
/// the compiler specializes all of it for the tree's type. See
/// ``SelectorTree``.
public struct SelectorMatcher<Tree: SelectorTree> {
  public typealias Element = Tree.Element

  /// The tree the elements are in.
  public let tree: Tree

  /// The scoping root: the element `:scope` represents, and the nesting
  /// selector `&` where it was not replaced (section 8.4, and CSS Nesting,
  /// section 4). When `nil` they represent the root of the document, as
  /// `:root` does.
  public var scope: Element? {
    didSet { relativeMatches = RelativeMatchCache() }
  }

  /// What `:has()` has answered so far, which depends on `scope`.
  @usableFromInline
  var relativeMatches = RelativeMatchCache<Element>()

  @inlinable
  public init(tree: Tree, scope: Element? = nil) {
    self.tree = tree
    self.scope = scope
  }

  /// Whether the element matches any selector of the list.
  @inlinable
  public func matches(_ selectors: SelectorList, _ element: Element) -> Bool {
    for selector in selectors.selectors where matches(selector, element) {
      return true
    }
    return false
  }

  /// Whether the element matches the selector. A selector with a
  /// pseudo-element matches no element; see
  /// ``matchesOriginatingElement(_:_:)``.
  @inlinable
  public func matches(_ selector: ComplexSelector, _ element: Element) -> Bool {
    selector.pseudoElement == nil && matchesOriginatingElement(selector, element)
  }

  /// Whether the element matches the selector's compound selectors, without
  /// regard to its pseudo-element: whether `element` is the originating
  /// element of the pseudo-element the selector represents. For a selector
  /// without a pseudo-element this is ``matches(_:_:)-(ComplexSelector,_)``.
  ///
  /// The pseudo-classes written after a pseudo-element (`::selection:hover`)
  /// are about the pseudo-element and are not looked at.
  @inlinable
  public func matchesOriginatingElement(_ selector: ComplexSelector, _ element: Element) -> Bool {
    let subject = selector.compounds.count - 1
    return match(selector, compoundIndex: subject, element, anchor: nil) == .matched
  }

  /// The specificity of the most specific selector of the list that the
  /// element matches (section 15), or `nil` when it matches none. A
  /// selector with a pseudo-element is matched against its originating
  /// element.
  @inlinable
  public func specificity(
    of selectors: SelectorList,
    matching element: Element
  ) -> SelectorSpecificity? {
    var result: SelectorSpecificity?
    for selector in selectors.selectors where matchesOriginatingElement(selector, element) {
      let specificity = selector.specificity
      if result.map({ $0 < specificity }) ?? true {
        result = specificity
      }
    }
    return result
  }
}

/// How an attempt to match a complex selector at one element ended. The
/// kinds of failure let the loops over ancestors and siblings stop as soon
/// as no other candidate can do better, instead of trying every
/// combination.
@usableFromInline
enum SelectorMatchResult {
  /// The selector matches.
  case matched
  /// It does not match here. Another candidate may.
  case mismatched
  /// It does not match here, and would not at any sibling of this element:
  /// what failed is about their shared ancestors.
  case noSiblingMatches
  /// It does not match here, and would not at any other candidate.
  case noCandidateMatches
}

/// The anchor of a relative selector: the element `:has()` is asked about,
/// and how the selector's first compound selector is related to it.
@usableFromInline
struct RelativeAnchor<Element: Equatable> {
  @usableFromInline var combinator: SelectorCombinator
  @usableFromInline var element: Element

  @inlinable
  init(combinator: SelectorCombinator, element: Element) {
    self.combinator = combinator
    self.element = element
  }
}
