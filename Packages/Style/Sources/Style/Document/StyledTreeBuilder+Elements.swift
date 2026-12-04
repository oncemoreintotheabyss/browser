import DOM
import Selectors
import StyleOutput

extension StyledTreeBuilder {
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
    let key = CacheKey(
      parent: parent, containerDisplay: container, matches: matches, pseudoElement: nil)
    let isCacheable = styleAttribute.isEmpty && !isRoot
    if isCacheable, let cached = cache[key] { return cached }
    let matched =
      ruleSet.declarations(of: matches) + ruleSet.styleAttributeDeclarations(styleAttribute)
    let computer = StyleComputer(
      parent: parent,
      root: isRoot ? nil : root,
      environment: resolver.environment,
      isRoot: isRoot,
      containerDisplay: container,
      fontMetrics: resolver.fontMetrics
    )
    let computed = resolver.compute(matched, computer: computer)
    if isCacheable { cache[key] = computed }
    return computed
  }

  /// The declarations of the element's `style` attribute: CSS Style
  /// Attributes, section 3. HTML, SVG, and MathML elements have one.
  private func styleAttributeDeclarations(of element: NodeID) -> [CascadeDeclaration] {
    let dom = matcher.tree.tree
    guard let text = dom.attribute(localName: "style", namespace: nil, of: element) else {
      return []
    }
    switch dom.namespaceURI(of: element) {
    case Namespace.html, Namespace.mathML, Namespace.svg:
      return Stylesheet.declarations(ofStyleAttribute: text)
    default:
      return []
    }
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
    let selected: Selectors.PseudoElement = kind == .before ? .before : .after
    let ruleSet = resolver.ruleSet
    let matches = ruleSet.matches(
      element, pseudoElement: selected, matcher: matcher, filter: ancestorFilter)
    guard !matches.entries.isEmpty else { return }
    let key = CacheKey(
      parent: style, containerDisplay: container, matches: matches, pseudoElement: kind)
    let computed: ComputedElement
    if let cached = cache[key] {
      computed = cached
    } else {
      let computer = StyleComputer(
        parent: style,
        root: root,
        environment: resolver.environment,
        isRoot: false,
        containerDisplay: container,
        fontMetrics: resolver.fontMetrics
      )
      computed = resolver.compute(ruleSet.declarations(of: matches), computer: computer)
      cache[key] = computed
    }
    guard case .items(let items) = computed.content, computed.style.display != .none else {
      return
    }
    let text = generatedText(items, of: element)
    let origin = origin(of: element, pseudoElement: kind)
    let pseudoNode = tree.appendElement(style: computed.style, origin: origin, to: styledNode)
    if !text.isEmpty {
      tree.appendText(text, origin: origin, to: pseudoNode)
    }
  }

  /// The text of a `content` list. Quotes nest across the document in tree
  /// order (CSS Generated Content 3, section 4.2): `open-quote` uses the
  /// quote for the current depth and goes one deeper, `close-quote` goes
  /// one shallower and uses that depth's, and "a close-quote or
  /// no-close-quote that would make the quote depth negative ... is
  /// ignored".
  /// `quotes` is not supported, so the quotes are `auto`'s for English:
  /// double curly quotes outside, single ones inside.
  mutating func generatedText(_ items: [GeneratedContent.Item], of element: NodeID) -> String {
    var text = ""
    for item in items {
      switch item {
      case .string(let string):
        text += string
      case .attribute(let name):
        text += matcher.tree.tree.attribute(localName: name, namespace: nil, of: element) ?? ""
      case .openQuote:
        text += quoteDepth == 0 ? "\u{201C}" : "\u{2018}"
        quoteDepth += 1
      case .noOpenQuote:
        quoteDepth += 1
      case .closeQuote:
        guard quoteDepth > 0 else { continue }
        quoteDepth -= 1
        text += quoteDepth == 0 ? "\u{201D}" : "\u{2019}"
      case .noCloseQuote:
        quoteDepth = max(quoteDepth - 1, 0)
      }
    }
    return text
  }
}
