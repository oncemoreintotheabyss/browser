import DOM
import Infra
import Selectors
import StyleOutput

extension StyledTreeBuilder {
  /// The local name of an HTML element, which the styled tree carries for
  /// HTML's element-specific rendering; nil in any other namespace.
  func htmlElementName(of element: NodeID) -> String? {
    let document = matcher.tree.tree
    guard document.namespaceURI(of: element) == .htmlNamespace else { return nil }
    return document.localName(of: element)
  }

  /// The computed values of an element.
  mutating func computeElement(
    _ element: NodeID,
    parent: ComputedElement,
    container: Display?,
    isRoot: Bool
  ) -> ComputedElement {
    let ruleSet = resolver.ruleSet
    let matches = ruleSet.matches(
      element, pseudoElement: nil, matcher: matcher, filter: ancestorFilter)
    let styleAttribute = styleAttributeDeclarations(of: element)
    let defaults =
      QuirksModeStylesheet.declarations(of: element, matcher: matcher, filter: ancestorFilter)
      + TableHints.centering(of: element, in: matcher.tree.tree, parent: parent.style)
    let hints =
      MarginQuirks.declarations(of: element, in: matcher.tree.tree)
      + PresentationalHints.declarations(of: element, in: matcher.tree.tree)
    let isCacheable =
      styleAttribute.isEmpty && defaults.isEmpty && hints.isEmpty && !isRoot
      && !ruleSet.usesTreeCounting
    let key =
      isCacheable
      ? cacheKey(parent: parent, containerDisplay: container, matches: matches, pseudoElement: nil)
      : nil
    if let key, let cached = cache[key] { return cached }
    let matched =
      ruleSet.defaultDeclarations(defaults) + ruleSet.declarations(of: matches)
      + ruleSet.presentationalHintDeclarations(hints)
      + ruleSet.styleAttributeDeclarations(styleAttribute)
    var computer = StyleComputer(
      parent: parent,
      root: isRoot ? nil : root,
      environment: resolver.environment,
      isRoot: isRoot,
      containerDisplay: container,
      fontMetrics: resolver.fontMetrics,
      pageColorSchemes: pageColorSchemes,
      linkColors: linkColors
    )
    if ruleSet.usesTreeCounting
      || styleAttribute.contains(where: { RuleSet.usesTreeCounting($0.declaration) })
    {
      computer.treeCounting = treeCounting(of: element)
    }
    let computed = resolver.compute(matched, computer: computer)
    if let key { cache[key] = computed }
    return computed
  }

  /// The element's index among its parent's element children, from 1, and
  /// their number.
  func treeCounting(of element: NodeID) -> TreeCounting {
    let dom = matcher.tree.tree
    guard let parent = dom.parent(of: element) else { return .placeholder }
    let siblings = dom.children(of: parent).filter { dom.kind(of: $0) == .element }
    let index = (siblings.firstIndex(of: element) ?? 0) + 1
    return TreeCounting(index: index, count: siblings.count)
  }

  /// The declarations of the element's `style` attribute: CSS Style
  /// Attributes, section 3. HTML, SVG, and MathML elements have one.
  private func styleAttributeDeclarations(of element: NodeID) -> [CascadeDeclaration] {
    let dom = matcher.tree.tree
    guard let text = dom.attribute(localName: "style", namespace: nil, of: element) else {
      return []
    }
    if let policy, !policy.allowsStyleAttribute(element, value: text, in: dom) { return [] }
    switch dom.namespaceURI(of: element) {
    case String.htmlNamespace, String.mathMLNamespace, String.svgNamespace:
      return Stylesheet.declarations(ofStyleAttribute: text)
    default:
      return []
    }
  }

  /// The computed values of one of the element's pseudo-elements, or nil
  /// when no rule names it.
  mutating func computePseudoElement(
    _ kind: StyleOutput.PseudoElement,
    of element: NodeID,
    style: ComputedElement,
    container: Display?
  ) -> ComputedElement? {
    let selected: Selectors.PseudoElement
    switch kind {
    case .after: selected = .after
    case .before: selected = .before
    case .marker: selected = .marker
    }
    let ruleSet = resolver.ruleSet
    let matches = ruleSet.matches(
      element, pseudoElement: selected, matcher: matcher, filter: ancestorFilter)
    guard !matches.entries.isEmpty else { return nil }
    let key =
      ruleSet.usesTreeCounting
      ? nil
      : cacheKey(
        parent: style, containerDisplay: container, matches: matches, pseudoElement: kind)
    if let key, let cached = cache[key] { return cached }
    var computer = StyleComputer(
      parent: style,
      root: root,
      environment: resolver.environment,
      isRoot: false,
      containerDisplay: container,
      fontMetrics: resolver.fontMetrics,
      pageColorSchemes: pageColorSchemes,
      linkColors: linkColors
    )
    if ruleSet.usesTreeCounting { computer.treeCounting = treeCounting(of: element) }
    let computed = resolver.compute(ruleSet.declarations(of: matches), computer: computer)
    if let key { cache[key] = computed }
    return computed
  }

  /// Adds `::before` or `::after` as the last child of the element's
  /// styled node, when rules give it a `content` that generates a box. CSS
  /// Generated Content 3, section 1: `normal` "for ::before and ::after ...
  /// computes to none", and `none` "on pseudo-elements ... inhibits the
  /// creation of the pseudo-element as if it had display: none".
  mutating func appendPseudoElement(
    _ kind: StyleOutput.PseudoElement,
    of element: NodeID,
    to styledNode: StyledNodeID,
    style: ComputedElement,
    container: Display?
  ) {
    guard
      let computed = computePseudoElement(kind, of: element, style: style, container: container),
      case .items(let items, _) = computed.content, computed.style.display != .none
    else { return }
    var counters = elementCounters(computed, of: element, parent: styledNode)
    let text = generatedText(items, of: element, counters: &counters)
    appendGeneratedNode(kind, of: element, style: computed, text: text, to: styledNode)
    counterScopes.record(
      counters.set, node: counters.creator, parent: styledNode.index, hasChildren: false)
  }

  /// Adds a pseudo-element's node and its text.
  mutating func appendGeneratedNode(
    _ kind: StyleOutput.PseudoElement,
    of element: NodeID,
    style: ComputedElement,
    text: String,
    to styledNode: StyledNodeID
  ) {
    let origin = origin(of: element, pseudoElement: kind)
    let pseudoNode = tree.appendElement(style: style.style, origin: origin, to: styledNode)
    if !text.isEmpty {
      tree.appendText(text, origin: origin, to: pseudoNode)
    }
  }
}
