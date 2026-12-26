extension TextMeasure {
  /// Whether this is enough running text for an article: one whole paragraph, and two or
  /// three sentences in all.
  var isArticle: Bool {
    longestRun >= Self.paragraphLength && running >= Self.articleLength
  }

  /// Whether this is enough text for an article without a whole paragraph, such as a poem or
  /// a photo story with a line under each picture: a lot of it, and hardly any in links.
  var isArticleInShortLines: Bool {
    running >= Self.articleInShortLinesLength && linked * 10 <= total
  }

  private static let articleInShortLinesLength = 1500
  private static let articleLength = 300
}
