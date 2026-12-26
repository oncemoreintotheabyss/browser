import DOM

extension Page {
  /// Makes paragraphs of the text in `article` that is in none: text right in a `div`, and
  /// text whose paragraphs are only two or more `br` apart.
  mutating func makeParagraphs(in article: NodeID) {
    let containers = [article] + elements(namedOneOf: Self.containers, in: article)
    for container in containers where hasBreaksOrText(container) {
      makeParagraphs(ofChildrenOf: container)
    }
    for paragraph in elements(namedOneOf: ["p"], in: article)
    where runs(in: paragraph).count > 1 || hasBreakAtAnEnd(paragraph) {
      makeParagraphs(ofChildrenOf: paragraph)
      unwrap(paragraph)
    }
  }

  /// Runs of text and inline elements, and between them blocks and the `br`s that end a
  /// paragraph.
  private struct Run {
    var nodes: [NodeID] = []
  }

  private func hasBreaksOrText(_ container: NodeID) -> Bool {
    let isPlain = tree.dom.isElement(container, namedOneOf: Self.containersOfParagraphs)
    return isPlain
      ? runs(in: container).contains(where: hasText)
      : runs(in: container).count > 1
        && tree.dom.children(of: container).contains { isBreak($0) }
  }

  private func hasText(_ run: Run) -> Bool {
    run.nodes.contains { node in
      !tree.dom.isElement(node, namedOneOf: ["svg"])
        && tree.dom.textContent(of: node)?.nonEmptyText != nil
    }
  }

  private func hasBreakAtAnEnd(_ paragraph: NodeID) -> Bool {
    let children = tree.dom.children(of: paragraph).filter { !isSpace($0) }
    return children.count > 1
      && [children.first, children.last].contains { $0.map(isBreak) ?? false }
  }

  /// Puts each run in `container` in a `p` of its own, without the `br`s around it. A run
  /// with only pictures stays as it is.
  private mutating func makeParagraphs(ofChildrenOf container: NodeID) {
    let runs = runs(in: container)
    let kept = Set(runs.flatMap(\.nodes))
    for run in runs where hasText(run) {
      let paragraph = makeElement("p")
      insert(paragraph, before: run.nodes[0])
      for node in run.nodes { append(node, to: paragraph) }
    }
    for child in tree.dom.children(of: container) where isBreak(child) && !kept.contains(child) {
      tree.dom.remove(child)
    }
  }

  private func runs(in container: NodeID) -> [Run] {
    var runs: [Run] = []
    var run = Run()
    var breaks: [NodeID] = []
    func isEmpty(_ run: Run) -> Bool { run.nodes.allSatisfy { isSpace($0) } }

    for child in tree.dom.children(of: container) {
      if isBreak(child) {
        breaks.append(child)
      } else if isSpace(child), !breaks.isEmpty {
        breaks.append(child)
      } else if isInline(child) {
        if breaks.count(where: { isBreak($0) }) > 1 {
          if !isEmpty(run) { runs.append(run) }
          run = Run()
        } else if !isEmpty(run) {
          run.nodes += breaks
        }
        breaks = []
        run.nodes.append(child)
      } else {
        if !isEmpty(run) { runs.append(run) }
        run = Run()
        breaks = []
      }
    }
    if !isEmpty(run) { runs.append(run) }
    return runs
  }

  private func isBreak(_ node: NodeID) -> Bool {
    tree.dom.isElement(node, namedOneOf: ["br"])
  }

  private func isSpace(_ node: NodeID) -> Bool {
    tree.dom.kind(of: node).isText && tree.dom.textContent(of: node)?.nonEmptyText == nil
  }

  /// Whether `node` is text, or an element of a line of text with no block in it.
  private func isInline(_ node: NodeID) -> Bool {
    if tree.dom.kind(of: node).isText { return true }
    return tree.dom.isInlineText(node)
      && tree.dom.descendants(of: node).allSatisfy { inner in
        tree.dom.kind(of: inner) != .element || tree.dom.isInlineText(inner)
          || tree.dom.isElement(inner, namedOneOf: ["br"])
          || tree.dom.namespaceURI(of: inner) != .htmlNamespace
      }
  }

  private static let containers: Set<String> = [
    "article", "blockquote", "dd", "div", "li", "main", "section", "td",
  ]

  /// Where text belongs in a paragraph even when it is the only one.
  private static let containersOfParagraphs: Set<String> = ["article", "div", "main", "section"]
}
