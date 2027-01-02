import CSSParser
import DOM
import Infra
import Selectors
import StyleOutput

/// Walks a document in tree order and builds its styled tree: every
/// element with its computed style, every text node, and `::before` and
/// `::after` where their `content` makes them (CSS Pseudo-Elements 4,
/// section 4).
///
/// The walk is a loop with an explicit stack, not recursion, because
/// documents can nest deeper than the call stack (the DOM package's
/// "Cloning walks with a loop" decision).
struct StyledTreeBuilder {
  let resolver: StyleResolver
  let matcher: SelectorMatcher<DOMSelectorTree>
  /// Which `style` attributes may apply; nil for all of them.
  let policy: (any InlineStylePolicy)?
  var tree = StyledTree()
  var nodes: [NodeID] = []
  /// Each DOM node's number in `nodes`.
  var numbers: [NodeID: UInt64] = [:]
  var styledNodes: [NodeID: StyledNodeID] = [:]
  /// Each element's computed custom properties, for the elements that
  /// have any; an element shares its parent's storage until it sets one.
  var customProperties: [NodeID: [String: [CSSComponentValue]]] = [:]
  /// Each element's `color-scheme` and `content`, where either is not `normal`.
  var ownProperties: [NodeID: OwnPropertyValues] = [:]
  /// The depth of nested quotes, for `open-quote` and `close-quote`.
  var quoteDepth = 0
  /// Counters, as the walk meets elements in tree order.
  var counterScopes = CounterScopes()
  /// The style-contained elements the walk is inside.
  var styleContainment = StyleContainment()
  /// Computed styles by everything that decides them, for elements without
  /// a `style` attribute: siblings matching the same rules under the same
  /// parent share one computation, and so one set of groups.
  var cache: [CacheKey: ComputedElement] = [:]
  /// The ancestors of the element being styled, for rejecting selectors
  /// early.
  var ancestorFilter = AncestorFilter()
  private(set) var root: StyleComputer.RootFont?
  /// The page's supported color schemes, from its `meta name=color-scheme`.
  private(set) var pageColorSchemes = ColorSchemeValue.normal
  /// The system colors the page's `body` sets for its links.
  private(set) var linkColors = LinkColors()

  /// The last parent hashed for a cache key, and its hash: siblings share
  /// a parent, and comparing one parent with the same one is a few pointer
  /// comparisons where hashing it walks every value.
  var parentHashMemo: (parent: ComputedElement, hash: Int)?

  struct CacheKey: Hashable {
    var parent: ComputedElement
    /// `parent`'s hash, computed once for all its children.
    var parentHash: Int
    var containerDisplay: Display?
    var matches: RuleSet.Matches
    var pseudoElement: StyleOutput.PseudoElement?

    func hash(into hasher: inout Hasher) {
      hasher.combine(parentHash)
      hasher.combine(containerDisplay)
      hasher.combine(matches)
      hasher.combine(pseudoElement)
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.parentHash == rhs.parentHash && lhs.matches == rhs.matches
        && lhs.containerDisplay == rhs.containerDisplay && lhs.pseudoElement == rhs.pseudoElement
        && lhs.parent == rhs.parent
    }
  }

  /// A cache key, hashing `parent` only when it is not the last parent.
  mutating func cacheKey(
    parent: ComputedElement,
    containerDisplay: Display?,
    matches: RuleSet.Matches,
    pseudoElement: StyleOutput.PseudoElement?
  ) -> CacheKey {
    let parentHash: Int
    if let memo = parentHashMemo, memo.parent == parent {
      parentHash = memo.hash
    } else {
      parentHash = parent.hashValue
      parentHashMemo = (parent, parentHash)
    }
    return CacheKey(
      parent: parent, parentHash: parentHash, containerDisplay: containerDisplay,
      matches: matches, pseudoElement: pseudoElement)
  }

  init(
    resolver: StyleResolver, matcher: SelectorMatcher<DOMSelectorTree>,
    policy: (any InlineStylePolicy)? = nil
  ) {
    self.resolver = resolver
    self.matcher = matcher
    self.policy = policy
  }

  private var dom: DOMTree { matcher.tree.tree }

  /// What is left to do, innermost last.
  private enum Step {
    /// Style a node and push its children.
    case visit(
      node: NodeID, parent: StyledNodeID, parentStyle: ComputedElement, container: Display?)
    /// After an element's children: add its `::after`.
    case finish(
      element: NodeID, styledNode: StyledNodeID, style: ComputedElement, container: Display?)
  }

  mutating func build(document: NodeID) -> StyledDocument {
    guard
      let rootElement = dom.children(of: document).first(where: { dom.kind(of: $0) == .element })
    else {
      return StyledDocument(tree: tree, nodes: nodes, styledNodes: styledNodes)
    }
    pageColorSchemes = Self.pageColorSchemes(in: dom, document: document)
    linkColors = LinkColors(root: rootElement, in: dom)
    let rootStyle = computeElement(rootElement, parent: .initial, container: nil, isRoot: true)
    let rootMetrics = resolver.fontMetrics?.metrics(of: rootStyle.style) ?? .fallback
    root = StyleComputer.RootFont(
      fontSize: rootStyle.style.fontSize,
      lineHeight: StyleComputer.lineHeightPixels(rootStyle.style, metrics: rootMetrics),
      metrics: rootMetrics)
    let rootNode = tree.setRoot(
      style: rootStyle.style,
      origin: origin(of: rootElement),
      elementName: htmlElementName(of: rootElement))
    styledNodes[rootElement] = rootNode
    recordCustomProperties(of: rootElement, rootStyle)
    let rootCounters = elementCounters(rootStyle, of: rootElement, parent: nil)
    counterScopes.record(rootCounters.set, node: rootNode.index, parent: nil, hasChildren: true)
    enterStyleContainment(rootStyle, node: rootNode, creator: rootCounters.creator)
    var steps: [Step] = []
    enter(rootElement, styledNode: rootNode, style: rootStyle, container: nil, steps: &steps)
    while let step = steps.popLast() {
      switch step {
      case .visit(let node, let parent, let parentStyle, let container):
        visit(node, parent: parent, parentStyle: parentStyle, container: container, steps: &steps)
      case .finish(let element, let styledNode, let style, let container):
        // The element is still in the ancestor filter here, which can
        // only make the filter say "maybe" more often, never wrongly "no".
        appendPseudoElement(
          .after, of: element, to: styledNode, style: style, container: container)
        counterScopes.finish(node: styledNode.index)
        if let depth = styleContainment.leave(node: styledNode.index) { quoteDepth = depth }
        ancestorFilter.pop()
      }
    }
    return StyledDocument(
      tree: tree, nodes: nodes, styledNodes: styledNodes, customProperties: customProperties,
      ownProperties: ownProperties, colorScheme: rootStyle.usedColorScheme)
  }

  /// Keeps an element's custom properties, `color-scheme`, and `content`
  /// for `StyledDocument`, when they are not the initial ones.
  private mutating func recordCustomProperties(of element: NodeID, _ style: ComputedElement) {
    let own = OwnPropertyValues(
      colorScheme: style.colorScheme, content: style.content, page: style.page,
      speech: style.speech, timelines: style.timelines)
    if !own.isNormal { ownProperties[element] = own }
    guard !style.customProperties.isEmpty else { return }
    customProperties[element] = style.customProperties
  }

  /// The page's supported color schemes: the `content` of the first HTML
  /// `meta` element named `color-scheme` (ASCII case-insensitively) whose
  /// content parses as `color-scheme`, or `normal` when there is none
  /// (HTML, section 4.2.5.4).
  static func pageColorSchemes(in dom: DOMTree, document: NodeID) -> ColorSchemeValue {
    for node in dom.descendants(of: document)
    where dom.localName(of: node) == "meta" && dom.namespaceURI(of: node) == .htmlNamespace {
      guard dom.attribute("name", of: node)?.asciiLowercased() == "color-scheme",
        let content = dom.attribute("content", of: node),
        let schemes = ColorSchemeProperty.parse(content: content)
      else { continue }
      return schemes
    }
    return .normal
  }

  private mutating func visit(
    _ node: NodeID,
    parent: StyledNodeID,
    parentStyle: ComputedElement,
    container: Display?,
    steps: inout [Step]
  ) {
    switch dom.kind(of: node) {
    case .element:
      let style = computeElement(node, parent: parentStyle, container: container, isRoot: false)
      let styledNode = tree.appendElement(
        style: style.style,
        origin: origin(of: node),
        elementName: htmlElementName(of: node),
        to: parent)
      styledNodes[node] = styledNode
      recordCustomProperties(of: node, style)
      let counters = elementCounters(style, of: node, parent: parent)
      counterScopes.record(
        counters.set, node: styledNode.index, parent: parent.index, hasChildren: true)
      enterStyleContainment(style, node: styledNode, creator: counters.creator)
      enter(node, styledNode: styledNode, style: style, container: container, steps: &steps)
    case .cdataSection, .text:
      let styledNode = tree.appendText(
        dom.data(of: node) ?? "", origin: origin(of: node), to: parent)
      styledNodes[node] = styledNode
    default:
      break
    }
  }

  /// Adds an element's `::before`, then schedules its children and its
  /// `::after`.
  ///
  /// The container its children (and pseudo-elements) see is the element,
  /// unless it is `display: contents`, which makes no box: then it is the
  /// element's own container.
  private mutating func enter(
    _ element: NodeID,
    styledNode: StyledNodeID,
    style: ComputedElement,
    container: Display?,
    steps: inout [Step]
  ) {
    let childContainer =
      style.style.display == .contents ? container : style.style.displayWithoutWebKitBox
    appendMarker(of: element, to: styledNode, style: style, container: childContainer)
    appendPseudoElement(
      .before, of: element, to: styledNode, style: style, container: childContainer)
    ancestorFilter.push(AncestorFilter.hashes(of: element, in: dom))
    steps.append(
      .finish(element: element, styledNode: styledNode, style: style, container: childContainer))
    for child in dom.children(of: element).reversed() {
      steps.append(
        .visit(node: child, parent: styledNode, parentStyle: style, container: childContainer))
    }
  }

  /// A new number for a DOM node, recorded so the styled tree can be mapped
  /// back to the DOM.
  mutating func origin(
    of node: NodeID,
    pseudoElement: StyleOutput.PseudoElement? = nil
  ) -> StyledNodeOrigin {
    if let number = numbers[node] {
      return StyledNodeOrigin(node: number, pseudoElement: pseudoElement)
    }
    let number = UInt64(nodes.count)
    nodes.append(node)
    numbers[node] = number
    return StyledNodeOrigin(node: number, pseudoElement: pseudoElement)
  }
}
