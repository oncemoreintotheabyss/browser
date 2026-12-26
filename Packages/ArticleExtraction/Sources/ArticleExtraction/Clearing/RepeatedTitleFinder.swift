import DOM

/// Finds the article's title where the article starts with it. Whoever shows an article shows
/// its title too, so it would stand there twice.
struct RepeatedTitleFinder {
  let dom: DOMTree
  let text: RunningText
  let title: ArticleTitle

  /// The heading that repeats the title, and everything before it that has no picture: the
  /// name of a section, a date, or a link to print. Nothing when running text comes first.
  func titleAndWhatIsBefore(in parts: [NodeID]) -> [NodeID] {
    var before: [NodeID] = []
    for part in parts {
      var next: NodeID? = part
      while let node = next {
        if title.isRepeated(by: node) {
          return before.filter { !dom.hasMedia(in: $0) } + [node]
        }
        if text[node].running > 0 {
          // The title may be further in, unless this is the running text itself.
          guard !dom.isTextElement(node) else { return [] }
          next = dom.firstChild(of: node)
        } else if dom.descendants(of: node).contains(where: title.isRepeated) {
          next = dom.firstChild(of: node)
        } else {
          before.append(node)
          next = dom.nextSibling(of: node)
        }
      }
    }
    return []
  }
}
