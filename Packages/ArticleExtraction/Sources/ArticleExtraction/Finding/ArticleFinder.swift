import DOM

/// Finds the part of a page that is its article: where the running text is.
///
/// `decisions/how-the-article-is-found.md` has the rules, and where each number is from.
struct ArticleFinder {
  private let body: NodeID
  private let dom: DOMTree
  private let text: RunningText

  init(body: NodeID, in dom: DOMTree, sentenceLength: Int = TextMeasure.sentenceLength) {
    self.body = body
    self.dom = dom
    text = RunningText(of: body, in: dom, sentenceLength: sentenceLength)
  }

  /// The parts of the article in `body`, in order: one element, and the neighbors that belong
  /// with it. Nil when there is too little running text for an article.
  static func parts(of body: NodeID, in dom: DOMTree) -> [NodeID]? {
    let finder = ArticleFinder(body: body, in: dom)
    let part = finder.narrowed(from: finder.landmark ?? body)
    if finder.text[part].isArticle { return finder.withNeighbors(part) }

    let lines = ArticleFinder(body: body, in: dom, sentenceLength: TextMeasure.lineLength)
    let partOfLines = lines.narrowed(from: lines.landmark ?? body)
    return lines.text[partOfLines].isArticleInShortLines ? lines.withNeighbors(partOfLines) : nil
  }

  /// The page's `article`, or else its `main`, when it has one clear choice.
  private var landmark: NodeID? {
    clearChoice(element: "article", role: "article") ?? clearChoice(element: "main", role: "main")
  }

  /// The one outermost such element that holds half the page's running text, unless another
  /// holds a fifth as much as it does: then the page is a list of articles.
  private func clearChoice(element: String, role: String) -> NodeID? {
    var outermost: [NodeID] = []
    var next = dom.following(body, within: body)
    while let node = next {
      let isMatch =
        text.isCounted(node)
        && (dom.isElement(node, namedOneOf: [element]) || dom.hasRole(in: [role], node))
      if isMatch { outermost.append(node) }
      next =
        isMatch
        ? dom.followingSkippingDescendants(node, within: body)
        : dom.following(node, within: body)
    }
    guard let choice = outermost.max(by: { text[$0].running < text[$1].running }) else {
      return nil
    }
    let running = text[choice].running
    let rivals = outermost.filter { $0 != choice && text[$0].running * 5 > running }
    return rivals.isEmpty && running > 0 && running * 2 >= text[body].running ? choice : nil
  }

  /// The smallest part of `start` that still holds nearly all its running text.
  private func narrowed(from start: NodeID) -> NodeID {
    var part = start
    while let child = childWithMostText(of: part), !dom.isTextElement(child),
      Double(text[child].running) >= Self.nearlyAll * Double(text[part].running)
    {
      part = child
    }
    return part
  }

  private func childWithMostText(of node: NodeID) -> NodeID? {
    dom.children(of: node)
      .filter { text[$0].running > 0 }
      .max { text[$0].running < text[$1].running }
  }

  /// `part` with the siblings that carry on its text: pages split an article where they put
  /// an advertisement, or keep its first paragraph apart. A sibling belongs when it is a
  /// paragraph or an element of the same kind, and is mostly running text. The heading right
  /// before such a sibling comes along.
  private func withNeighbors(_ part: NodeID) -> [NodeID] {
    guard part != body, let parent = dom.parent(of: part) else { return [part] }
    let siblings = dom.children(of: parent).filter { dom.kind(of: $0) == .element }
    let isWithText = siblings.map { carriesOn(part, in: $0) }
    return siblings.indices.filter { index in
      if siblings[index] == part || isWithText[index] { return true }
      let next = index + 1
      return (dom.headingLevel(of: siblings[index]) ?? 1) > 1 && next < siblings.count
        && isWithText[next]
    }
    .map { siblings[$0] }
  }

  private func carriesOn(_ part: NodeID, in sibling: NodeID) -> Bool {
    guard sibling != part else { return false }
    let measure = text[sibling]
    guard measure.running > 0, measure.running * 5 >= measure.total * 3 else { return false }
    if dom.localName(of: sibling) == "p" { return true }
    // Without a class nothing says that the two are the same kind of part.
    guard let kind = dom.attribute("class", of: part)?.nonEmptyText else { return false }
    return dom.localName(of: sibling) == dom.localName(of: part)
      && dom.attribute("class", of: sibling)?.nonEmptyText == kind
  }

  /// The share of the running text that a smaller part has to hold to be taken instead.
  private static let nearlyAll = 0.85
}
