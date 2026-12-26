import DOM

/// The article's title, to know it again where the page shows it.
struct ArticleTitle {
  private let dom: DOMTree
  private let titles: [String]

  init(_ titles: [String?], in dom: DOMTree) {
    self.dom = dom
    self.titles = titles.compactMap { $0?.lettersAndDigits }.filter { !$0.isEmpty }
  }

  /// Whether `node` is a first or second heading that repeats a title.
  func isRepeated(by node: NodeID) -> Bool {
    guard let level = dom.headingLevel(of: node), level <= 2 else { return false }
    return isSaid(in: (dom.textContent(of: node) ?? "").lettersAndDigits)
  }

  /// Whether `words`, as `lettersAndDigits` gives them, are what a title says, or most of
  /// it: a page's title can also name the site.
  func isSaid(in words: String) -> Bool {
    guard !words.isEmpty else { return false }
    return titles.contains { title in
      title == words || (words.count >= Self.longEnough && title.contains(words))
    }
  }

  /// The letters a heading needs for a title that contains it to be no accident.
  private static let longEnough = 12
}
