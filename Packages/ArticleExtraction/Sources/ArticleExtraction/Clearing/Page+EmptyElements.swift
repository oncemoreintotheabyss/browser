import DOM

extension Page {
  /// Takes out of `article` the elements that show nothing: no text, picture, or line, and
  /// nothing that a link leads to.
  mutating func removeEmptyElements(in article: NodeID) {
    let targets = linkTargets(in: article)
    // From the last to the first, so that what only held empty elements is empty in turn.
    for node in tree.dom.descendants(of: article).reversed() {
      if tree.dom.kind(of: node) == .comment || isEmpty(node, targets: targets) {
        tree.dom.remove(node)
      }
    }
  }

  private func isEmpty(_ node: NodeID, targets: Set<String>) -> Bool {
    let dom = tree.dom
    // What is in a drawing or a formula is not ours to judge.
    guard dom.namespaceURI(of: node) == .htmlNamespace,
      !dom.isElement(node, namedOneOf: Self.shownWhenEmpty),
      dom.children(of: node).allSatisfy({ isSpace($0, in: node) })
    else { return false }
    return !isTarget(node, of: targets)
  }

  /// Whether `child` is whitespace that shows nothing, or a `br` that only keeps a paragraph
  /// open for space. Between two words they do show: a `span` can hold the space alone.
  private func isSpace(_ child: NodeID, in node: NodeID) -> Bool {
    if tree.dom.isElement(child, namedOneOf: ["br"]) { return !tree.dom.isInlineText(node) }
    guard tree.dom.kind(of: child).isText, let text = tree.dom.textContent(of: child) else {
      return false
    }
    return text.isEmpty || (text.nonEmptyText == nil && !tree.dom.isInlineText(node))
  }

  /// Elements that mean something without content, by HTML: the void ones, embedded content,
  /// and a table's cells, whose place counts.
  private static let shownWhenEmpty: Set<String> = [
    "area", "audio", "br", "canvas", "col", "colgroup", "embed", "hr", "iframe", "img", "math",
    "object", "param", "source", "svg", "td", "th", "track", "video", "wbr",
  ]
}
