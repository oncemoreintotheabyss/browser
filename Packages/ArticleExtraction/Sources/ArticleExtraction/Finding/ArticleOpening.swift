import DOM

/// The first paragraphs of an article that stand apart from the rest: the line or two, and
/// the picture, that many news sites put under the title in a header of their own.
struct ArticleOpening {
  let dom: DOMTree
  let text: RunningText
  let title: ArticleTitle
  /// What the page says the article is about.
  let excerpt: String?

  /// The figures, and the paragraphs and headings with running text, between the title and `parts`, in order.
  /// None when the page's title is not a heading before them. A short one that is also
  /// the excerpt stays out, as whoever shows the article has it already, and so does a line
  /// with the date.
  func elements(before parts: [NodeID], in body: NodeID) -> [NodeID] {
    guard let first = parts.first, first != body else { return [] }
    var opening: [NodeID] = []
    var isAfterTitle = false
    var next = dom.following(body, within: body)
    while let node = next, node != first {
      if title.isRepeated(by: node) {
        isAfterTitle = true
        opening = []
      }
      let isParagraph =
        dom.isElement(node, namedOneOf: ["h2", "h3", "h4", "p"]) && text[node].running > 0
      let isFigure = dom.isElement(node, namedOneOf: ["figure"]) && dom.hasMedia(in: node)
      if isAfterTitle, isFigure || (isParagraph && !isAlreadyKnown(node)) { opening.append(node) }
      next =
        isParagraph || isFigure
        ? dom.followingSkippingDescendants(node, within: body)
        : dom.following(node, within: body)
    }
    return opening
  }

  private func isAlreadyKnown(_ node: NodeID) -> Bool {
    let words = (dom.textContent(of: node) ?? "").lettersAndDigits
    if title.isSaid(in: words) { return true }
    if dom.descendants(of: node).contains(where: { dom.isElement($0, namedOneOf: ["time"]) }) {
      return true
    }
    return text[node].longestRun < TextMeasure.paragraphLength
      && excerpt?.lettersAndDigits.contains(words) ?? false
  }
}
