import DOM

extension Page {
  /// The text of the first paragraph in `article` that says something, or of the first with
  /// any text when none does: a page may start with a date, `Contents`, a row of links, or a
  /// note that another article has the same name.
  func firstParagraph(of article: NodeID) -> String? {
    let paragraphs = elements(namedOneOf: ["p"], in: article)
      .filter { !isBesideTheText($0) && shownText(of: $0, withLinks: true) != nil }
    let first = paragraphs.first { hasSentence($0) } ?? paragraphs.first
    return first.flatMap { shownText(of: $0, withLinks: true) }
  }

  /// Whether `paragraph` is in a note, a table, or the caption of a figure.
  private func isBesideTheText(_ paragraph: NodeID) -> Bool {
    tree.dom.ancestors(of: paragraph).contains { ancestor in
      tree.dom.hasRole(in: ["note"], ancestor)
        || tree.dom.isElement(ancestor, namedOneOf: ["figure", "figcaption", "table"])
    }
  }

  private func hasSentence(_ paragraph: NodeID) -> Bool {
    guard let text = shownText(of: paragraph, withLinks: false) else { return false }
    return text.count >= TextMeasure.sentenceLength || text.last.map(Self.ends.contains) ?? false
  }

  private func shownText(of paragraph: NodeID, withLinks: Bool) -> String? {
    var text = ""
    var next = tree.dom.following(paragraph, within: paragraph)
    while let node = next {
      let isSkipped = !withLinks && tree.dom.isLinkElsewhere(node)
      if tree.dom.isElement(node, namedOneOf: ["br"]) { text += " " }
      if tree.dom.kind(of: node).isText { text += tree.dom.textContent(of: node) ?? "" }
      next =
        isSkipped
        ? tree.dom.followingSkippingDescendants(node, within: paragraph)
        : tree.dom.following(node, within: paragraph)
    }
    return text.nonEmptyText
  }

  /// What a sentence ends with, in the scripts of the pages looked at.
  private static let ends: Set<Character> = [".", "!", "?", "。", "！", "？"]
}
