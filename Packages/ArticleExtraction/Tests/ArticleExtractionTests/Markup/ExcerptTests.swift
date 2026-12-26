import ArticleExtraction
import Testing

@Suite struct ExcerptTests {
  @Test func isTheFirstParagraphWithASentenceWhenThePageStatesNone() throws {
    let article = try #require(try FixturePage("Markup/excerpt-from-the-text").article)
    #expect(article.excerpt == "The river rose early.")
  }
}
