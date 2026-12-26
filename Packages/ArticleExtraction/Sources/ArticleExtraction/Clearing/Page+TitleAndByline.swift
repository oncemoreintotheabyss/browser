import DOM

extension Page {
  /// Who wrote the article, by the page's own text. The line that says so leaves the article,
  /// since whoever shows an article shows its byline too; when the page's metadata names
  /// `stated`, only a line that says the same.
  mutating func takeByline(of parts: [NodeID], stated: String?) -> String? {
    guard let byline = BylineFinder(page: self).byline(of: parts) else { return stated }
    if let stated {
      let line = tree.dom.textContent(of: byline.line)?.lettersAndDigits ?? ""
      guard line.contains(stated.lettersAndDigits) else { return stated }
    }
    tree.dom.remove(byline.line)
    return stated ?? byline.text
  }

  /// The paragraphs of the article that stand between its title and `parts`.
  func opening(of parts: [NodeID], metadata: PageMetadata) -> [NodeID] {
    guard let body else { return [] }
    return ArticleOpening(
      dom: tree.dom, text: RunningText(of: body, in: tree.dom), title: articleTitle(metadata.title),
      excerpt: metadata.excerpt
    ).paragraphs(before: parts, in: body)
  }

  /// Takes the article's title out of its text when it starts with it.
  mutating func removeRepeatedTitle(_ title: String?, from parts: [NodeID]) {
    guard let body else { return }
    let finder = RepeatedTitleFinder(
      dom: tree.dom, text: RunningText(of: body, in: tree.dom), title: articleTitle(title))
    for node in finder.titleAndWhatIsBefore(in: parts) where !parts.contains(node) {
      tree.dom.remove(node)
    }
  }

  private func articleTitle(_ title: String?) -> ArticleTitle {
    ArticleTitle([title, DocumentTitle(of: self).text], in: tree.dom)
  }
}
